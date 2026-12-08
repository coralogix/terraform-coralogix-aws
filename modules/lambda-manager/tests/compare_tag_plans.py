"""Compare the two expanded Lambda destination plans from terraform test -json -verbose."""

import json
import sys

plans = {}
for line in sys.stdin:
    event = json.loads(line)
    print(event["@message"])
    if event["type"] == "diagnostic":
        print(event["diagnostic"]["detail"])
    if (
        event["type"] == "test_plan"
        and event["@testfile"] == "tests/reconcile_wiring.tftest.hcl"
        and event["@testrun"] in ("lambda_without_tags", "lambda_destination_wiring")
    ):
        plans[event["@testrun"]] = {
            change["address"]: change["change"]["after"]
            for change in event["test_plan"]["resource_changes"]
        }

baseline = plans["lambda_without_tags"]
tagged = plans["lambda_destination_wiring"]
invocation = "aws_lambda_invocation.trigger_lambda_for_first_time"
function = "module.lambda.aws_lambda_function.this[0]"

assert tagged[invocation]["input"] == baseline[invocation]["input"], (
    "Caller tags changed the reconcile input (including ConfigHash)"
)
assert tagged[function]["environment"] == baseline[function]["environment"], (
    "Caller tags changed the Lambda environment"
)

for address in (
    function,
    "module.lambda.aws_iam_role.lambda[0]",
    "module.lambda.aws_cloudwatch_log_group.lambda[0]",
):
    original = baseline[address]["tags"]
    assert "CostCenter" not in original, f"Unexpected baseline CostCenter on {address}"
    expected = {**original, "CostCenter": "observability"}
    assert tagged[address]["tags"] == expected, f"Unexpected caller tags on {address}"

print("Reconcile input, Lambda environment, and child resource tags passed.")
