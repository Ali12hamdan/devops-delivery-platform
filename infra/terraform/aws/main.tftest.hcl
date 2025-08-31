mock_provider "aws" {}
run "private_host" {
  command = plan
  variables {
    ami               = "ami-0123456789abcdef0"
    subnet_id         = "subnet-0123456789abcdef0"
    security_group_id = "sg-0123456789abcdef0"
  }
  assert {
    condition     = !aws_instance.app_server.associate_public_ip_address && aws_instance.app_server.metadata_options[0].http_tokens == "required" && aws_instance.app_server.root_block_device[0].encrypted
    error_message = "The clock host needs private networking, IMDSv2 and encrypted storage."
  }
}
