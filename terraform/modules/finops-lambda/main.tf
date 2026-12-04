data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda/auto_scheduler.py"
  output_path = "${path.module}/lambda/auto_scheduler.zip"
}

resource "aws_iam_role" "lambda_role" {
  name = "${var.name_prefix}-finops-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "basic_logs" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Quyen Least-Privilege: Chi cho phep Stop/Start EC2 co tag AutoStop=true va update dung EKS NodeGroup
resource "aws_iam_role_policy" "finops_policy" {
  name = "${var.name_prefix}-finops-policy"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ec2:DescribeInstances"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["ec2:StartInstances", "ec2:StopInstances"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:ResourceTag/AutoStop"    = "true"
            "aws:ResourceTag/Environment" = var.environment
          }
        }
      },
      {
        Effect   = "Allow"
        Action   = ["eks:DescribeNodegroup", "eks:UpdateNodegroupConfig"]
        Resource = "*"
      }
    ]
  })
}

resource "aws_lambda_function" "scheduler" {
  function_name    = "${var.name_prefix}-finops-scheduler"
  role             = aws_iam_role.lambda_role.arn
  handler          = "auto_scheduler.lambda_handler"
  runtime          = "python3.12"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  timeout          = 30

  environment {
    variables = {
      ENVIRONMENT        = var.environment
      EKS_CLUSTER_NAME   = var.eks_cluster_name
      EKS_NODEGROUP_NAME = var.eks_nodegroup_name
      START_DESIRED_SIZE = "2"
    }
  }
}

# EventBridge Rule: 19:00 gio Viet Nam (12:00 UTC) tu Thu 2 den Thu 6 -> STOP
resource "aws_cloudwatch_event_rule" "stop_schedule" {
  name                = "${var.name_prefix}-finops-stop"
  schedule_expression = "cron(0 12 ? * MON-FRI *)"
}

resource "aws_cloudwatch_event_target" "stop_target" {
  rule  = aws_cloudwatch_event_rule.stop_schedule.name
  arn   = aws_lambda_function.scheduler.arn
  input = jsonencode({ action = "stop", dry_run = false })
}

resource "aws_lambda_permission" "allow_stop" {
  statement_id  = "AllowEventBridgeStop"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.scheduler.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.stop_schedule.arn
}

# EventBridge Rule: 08:00 gio Viet Nam (01:00 UTC) tu Thu 2 den Thu 6 -> START
resource "aws_cloudwatch_event_rule" "start_schedule" {
  name                = "${var.name_prefix}-finops-start"
  schedule_expression = "cron(0 1 ? * MON-FRI *)"
}

resource "aws_cloudwatch_event_target" "start_target" {
  rule  = aws_cloudwatch_event_rule.start_schedule.name
  arn   = aws_lambda_function.scheduler.arn
  input = jsonencode({ action = "start", dry_run = false })
}

resource "aws_lambda_permission" "allow_start" {
  statement_id  = "AllowEventBridgeStart"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.scheduler.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.start_schedule.arn
}
