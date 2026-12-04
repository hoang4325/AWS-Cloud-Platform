import json
import os
import boto3

ec2 = boto3.client("ec2")
eks = boto3.client("eks")

ENVIRONMENT = os.environ.get("ENVIRONMENT", "dev")
EKS_CLUSTER_NAME = os.environ.get("EKS_CLUSTER_NAME", "")
EKS_NODEGROUP_NAME = os.environ.get("EKS_NODEGROUP_NAME", "")
START_DESIRED_SIZE = int(os.environ.get("START_DESIRED_SIZE", "2"))


def lambda_handler(event, context):
    action = event.get("action", "stop").lower()
    dry_run = bool(event.get("dry_run", False))
    summary = {"action": action, "dry_run": dry_run, "ec2": [], "eks": "skipped"}

    # 1. Tim EC2 mang dong thoi 2 tag: Environment=dev va AutoStop=true
    state_filter = "running" if action == "stop" else "stopped"
    resp = ec2.describe_instances(
        Filters=[
            {"Name": "tag:Environment", "Values": [ENVIRONMENT]},
            {"Name": "tag:AutoStop", "Values": ["true"]},
            {"Name": "instance-state-name", "Values": [state_filter]},
        ]
    )

    instance_ids = [
        inst["InstanceId"]
        for res in resp.get("Reservations", [])
        for inst in res.get("Instances", [])
    ]

    if instance_ids:
        summary["ec2"] = instance_ids
        if not dry_run:
            if action == "stop":
                ec2.stop_instances(InstanceIds=instance_ids)
            elif action == "start":
                ec2.start_instances(InstanceIds=instance_ids)

    # 2. Scale EKS Managed Node Group ve 0 (khi stop) hoac ve START_DESIRED_SIZE (khi start)
    if EKS_CLUSTER_NAME and EKS_NODEGROUP_NAME:
        target_size = 0 if action == "stop" else START_DESIRED_SIZE
        summary["eks"] = f"{EKS_CLUSTER_NAME}/{EKS_NODEGROUP_NAME} -> desiredSize={target_size}"
        if not dry_run:
            eks.update_nodegroup_config(
                clusterName=EKS_CLUSTER_NAME,
                nodegroupName=EKS_NODEGROUP_NAME,
                scalingConfig={"desiredSize": target_size},
            )

    print(json.dumps(summary))
    return {"statusCode": 200, "body": summary}
