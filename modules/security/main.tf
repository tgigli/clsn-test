resource "aws_wafv2_web_acl" "public_api" {
  name  = "${var.name_prefix}-public-api"
  scope = "REGIONAL"

  default_action {
    allow {}
  }

  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 1

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "${replace(var.name_prefix, "-", "")}CommonRules"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "${replace(var.name_prefix, "-", "")}PublicApi"
    sampled_requests_enabled   = true
  }

}

resource "aws_wafv2_web_acl_association" "public_api" {
  resource_arn = var.public_api_stage_arn
  web_acl_arn  = aws_wafv2_web_acl.public_api.arn
}
