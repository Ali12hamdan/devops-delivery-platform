mock_provider "docker" {}
run "local_clock" {
  command = plan
  assert {
    condition     = output.url == "http://127.0.0.1:8081" && one(docker_container.clock.ports).ip == "127.0.0.1"
    error_message = "The demo should only listen on loopback."
  }
}
run "reject_invalid_port" {
  command = plan
  variables {
    port = 65536
  }
  expect_failures = [var.port]
}
