# Infrastructure checks

Each Terraform root can run independently. The Ansible deployment targets a
dedicated host. A local checkout needs no cloud credentials for the checks
below.

```sh
make terraform
make ansible
```

Use Terraform 1.13.5 and Ansible Core 2.21 with Python 3.12 to match CI.
Terraform downloads the providers selected by the committed lockfiles. The
tests use `mock_provider` and `command = plan`. The Ansible target parses the
playbook with an example inventory and makes no SSH connection.

## Inspect the three plans

| Root | Inputs and behavior | Test coverage |
| --- | --- | --- |
| [Docker](../infra/terraform/docker/main.tf) | Builds the Go image from this checkout and binds the container to port 8081 on loopback | Binding and invalid port rejection |
| [AWS](../infra/terraform/aws/main.tf) | Takes a region, AMI, subnet and security group. Returns the instance's private IP | No public IP, encrypted root volume and required IMDSv2 tokens |
| [GitHub](../infra/terraform/github/main.tf) | Reads [teams](../infra/terraform/github/teams.csv) and [repository access](../infra/terraform/github/access.csv) from CSV. Takes a sandbox organization and optional existing members | Team permissions, membership defaults and protected branches |

The AWS example needs an approved Ubuntu 24.04 x86 image for the selected
region and a network path from the controller. The GitHub example needs an
organization that supports branch protection for private repositories.
Credentials belong in provider-standard environment variables or local
credential stores. Real deployments can incur charges or change team access.
Review a plan and establish a protected state backend first. Keep state, plans
and local variable files outside version control.

## Configure an Ubuntu host

[The playbook](../infra/ansible/site.yml) uses two roles. The first installs
Docker and Compose from the Ubuntu repositories. The second copies an explicit
list of build inputs to `/opt/moscow-clock`, reconciles both containers and
checks the HTTP probes. It uses the same [Compose file](../compose.yaml) as
the local setup.

1. Choose a dedicated Ubuntu 24.04 host with SSH and sudo access.
2. Copy `infra/ansible/inventory/example.ini` to the ignored file
   `infra/ansible/inventory/inventory.local.ini`. Replace the sample hostname
   and SSH user.
3. Review the resolved targets before deploying.

```sh
inventory=infra/ansible/inventory/inventory.local.ini
ansible-playbook -i "$inventory" infra/ansible/site.yml --list-hosts
```

For an approved deployment, run the same command without `--list-hosts`.
Both ports remain on the host's loopback interface. To preview remotely, use
an SSH tunnel such as `ssh -N -L 5000:127.0.0.1:5000 ubuntu@your-host`.

For AWS discovery, [the optional EC2 inventory](../infra/ansible/inventory/clock.aws_ec2.yml)
requires the `amazon.aws` collection, boto3 and read access to EC2 inventory.
It selects running instances tagged `Project=moscow-clock` in `us-east-1`.
Match the region to your plan and verify the host list before using it.
