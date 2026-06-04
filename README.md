# hermes-sre

Hermes Agent running in Docker, configured for SRE and DevOps daily work.
Backed by AWS Bedrock (Claude Sonnet 4.6) with credentials supplied via aws-runas.
Supports Slack, Microsoft Teams, GitHub, and Jira integrations out of the box,
plus configurable bind mounts for your local repos, infra configs, and runbooks.


## Overview

This project packages Hermes Agent into a self-contained Docker environment
purpose-built for SRE/DevOps engineers. The container ships with the tools you
already reach for every day: aws cli, kubectl, helm, git, jq, curl, and more.

Hermes acts as a conversational AI agent that can plan and execute multi-step
tasks — running kubectl commands, querying Jira, opening GitHub PRs, posting
Slack messages, reading your runbooks, and anything else you can describe in
plain English.

You bring your own AWS profile (with Bedrock access) and run everything with
a single command:

    aws-runas -E <your-profile> ./start.sh

No API keys to manage. No Python environment to maintain on your laptop.


## Prerequisites

Before you start, make sure the following are installed on your host machine:

1. Docker (20.10+)
   https://docs.docker.com/engine/install/

2. docker-compose (v2 plugin or standalone v1.29+)
   Verify: docker compose version   OR   docker-compose version

3. aws-runas
   https://github.com/mmmorris1975/aws-runas
   Used to inject short-lived AWS credentials into the container environment.
   Install via your package manager or download the binary from the releases page.

4. An AWS profile with Bedrock access
   Your AWS profile must have permission to call:
     bedrock:InvokeModel
     bedrock:InvokeModelWithResponseStream
   on the us.anthropic.claude-sonnet-4-6 model in your chosen region.
   Make sure the model is enabled in your AWS Bedrock console under
   "Model access" for the target region (default: eu-west-1).


## Directory Structure

    hermes-sre/
    |-- Dockerfile              Container definition (python:3.12-slim + SRE tools)
    |-- docker-compose.yml      Service definition, volume mounts, env wiring
    |-- .env.example            Template for all environment variables
    |-- .env                    Your local secrets — created by setup.sh, never commit this
    |-- setup.sh                First-time setup script
    |-- start.sh                Launch interactive Hermes chat
    |-- start-gateway.sh        Run Hermes as a persistent Slack/Teams gateway
    |-- stop.sh                 Stop all containers
    |-- rebuild.sh              Force-rebuild the image (e.g. after hermes-agent updates)
    |-- hermes-config/
    |   `-- config.yaml         Hermes config template (copied to hermes-data/ on setup)
    `-- hermes-data/            Created on first run — persistent agent data
        `-- config.yaml         Live Hermes config (edit this to tune behaviour)


## First-Time Setup

1. Download or clone this project:

       git clone <repo-url> hermes-sre
       cd hermes-sre

   Or just unzip the archive and cd into it.

2. Run the setup script:

       ./setup.sh

   This will:
   - Check that docker, docker-compose, and aws-runas are on your PATH
   - Copy .env.example to .env
   - Copy the Hermes config template to hermes-data/config.yaml
   - Build the Docker image (takes a few minutes the first time)

3. Edit .env with your tokens and paths:

       vim .env

   At minimum, set WORKSPACE_FOLDER_* and KUBECONFIG_PATH to point at real
   directories on your machine. Leave AWS credentials commented out — those
   come from aws-runas at runtime.

   Fill in any integration tokens you want (Slack, Teams, GitHub, Jira).
   Anything left blank is simply not available to the agent — it won't break.

4. Optionally edit hermes-data/config.yaml to adjust agent behaviour,
   turn on/off memory, change approval mode, etc.


## Starting Hermes Interactively

    aws-runas -E <your-aws-profile> ./start.sh

This injects fresh AWS credentials into your shell environment, sources your
.env file for integration tokens, then drops you into an interactive Hermes
chat session inside the container.

You can type natural-language requests and Hermes will plan and execute them,
asking for approval before any destructive or sensitive operations (configurable
via approvals.mode in hermes-data/config.yaml).

To exit the session, type /exit or press Ctrl+D.

Your conversation history, memory, and skills are persisted in the hermes-data
Docker volume across sessions.


## Connecting to Slack

1. Set SLACK_BOT_TOKEN and SLACK_APP_TOKEN in .env (see comments in .env.example
   for how to create the Slack app and which scopes to add).

2. Start Hermes and run the interactive gateway setup:

       aws-runas -E <your-profile> ./start.sh

   Inside the container:

       hermes gateway setup

   Follow the prompts. Hermes will store the gateway configuration in the
   hermes-data volume for future sessions.

3. To run Hermes as a persistent Slack bot:

       aws-runas -E <your-profile> ./start-gateway.sh

   Hermes will connect via Socket Mode and respond to @mentions and DMs.

Note: Bot token needs at minimum: chat:write, channels:history, app_mentions:read.
App-level token (xapp-) needs connections:write for Socket Mode.


## Connecting to Microsoft Teams

Option A — Incoming webhook (one-way, notifications only):
  Set TEAMS_WEBHOOK_URL in .env to the webhook URL from a Teams channel connector.
  Hermes can post messages to that channel on request.

Option B — Full two-way gateway:
  Inside the container, run:

      hermes gateway setup

  Select Teams and follow the prompts. You will need an Azure app registration
  with the Bot Framework configured.

For most SRE use cases, Option A (webhook) is sufficient for alert routing and
status updates. Use Option B if you want to chat with Hermes from within Teams.


## Connecting to GitHub

1. Create a Personal Access Token at https://github.com/settings/tokens
   Recommended scopes for SRE work: repo, workflow, read:org, read:packages

2. Set GITHUB_TOKEN in .env.

3. The gh CLI is not pre-installed in the container but the GITHUB_TOKEN
   environment variable is available for any tool or script that respects it.
   Hermes can use the GitHub API directly via its built-in tools to:
   - List and create issues and PRs
   - Trigger and inspect workflow runs
   - Read file contents from repositories
   - Search code and commits

Example prompts:
   "List open PRs in org/my-repo that are more than 3 days old"
   "Trigger the deploy workflow on main branch of org/my-service"
   "Create a GitHub issue for the alert we just investigated"


## Connecting to Jira

1. Generate an API token at:
   https://id.atlassian.com/manage-profile/security/api-tokens

2. Set in .env:
   JIRA_URL=https://mycompany.atlassian.net
   JIRA_EMAIL=you@mycompany.com
   JIRA_TOKEN=<your-api-token>

3. Hermes has built-in Jira awareness via its tools. You can ask it to:
   - Query issues by JQL
   - Create and update tickets
   - Transition issue status
   - Add comments and attach logs

Example prompts:
   "Create a Jira incident ticket in the OPS project for the prod database outage"
   "List all open P1 tickets assigned to me"
   "Update INFRA-4521 with a comment summarising what we found"
   "Transition OPS-1234 to In Progress"


## Mounting Your Own Folders

Edit the WORKSPACE_FOLDER_* variables in .env to point at directories on your
host machine. These get bind-mounted read-only into the container.

    WORKSPACE_FOLDER_1=/home/youruser/projects     -> /workspace/projects
    WORKSPACE_FOLDER_2=/home/youruser/infra        -> /workspace/infra
    WORKSPACE_FOLDER_3=/home/youruser/runbooks     -> /workspace/runbooks

Hermes can read files from these paths, which means you can say things like:
   "Read the runbook at /workspace/runbooks/db-failover.md and walk me through it"
   "Review the Terraform in /workspace/infra/prod/rds/ for security issues"

To allow write access (e.g. for Hermes to edit files), remove the :ro flag
from the relevant volume entry in docker-compose.yml.

To add more mounts, add additional volume entries directly in docker-compose.yml:

    - /home/youruser/configs:/workspace/configs:ro

Restart the container after any docker-compose.yml changes.


## Useful Hermes Commands for SRE Work

The following are example prompts that work well with this setup.
Just type them at the Hermes chat prompt.

Kubernetes:
  "List all pods in the payments namespace that are not Running"
  "Show me the last 100 log lines from the api-gateway pod"
  "Describe the failing deployment in namespace staging"
  "What events are there in the kube-system namespace in the last 10 minutes?"
  "Scale the worker deployment to 5 replicas in production"

AWS:
  "List all EC2 instances tagged Environment=prod that are stopped"
  "What's the current CPU utilisation of the RDS cluster in eu-west-1?"
  "Show me any CloudWatch alarms in ALARM state right now"
  "What IAM policies are attached to the ci-runner role?"

Incident Response:
  "We have elevated 5xx errors on the payment service. Help me investigate."
  "Create an incident timeline from these log snippets: [paste logs]"
  "Draft a postmortem for the outage we just resolved"
  "Write a status page update for a partial payment processing degradation"

Infrastructure as Code:
  "Review /workspace/infra/prod/main.tf and flag any security concerns"
  "What does this Helm values file do? [paste content]"
  "Generate a Kubernetes NetworkPolicy that restricts egress for the api pod"

Jira / GitHub:
  "Create a Jira ticket for the memory leak we found in the auth service"
  "List open GitHub Actions runs that failed in the last hour"
  "Summarise the diff in PR #342 in org/platform-services"

General:
  "What kubectl commands should I run to debug a CrashLoopBackOff?"
  "Explain this AWS error message: [paste error]"
  "Write a bash script to rotate the secrets in AWS Secrets Manager for service X"


## Refreshing AWS Credentials

aws-runas injects temporary STS credentials that expire (typically after 1 or 8
hours depending on your role configuration).

When credentials expire, Bedrock calls will start returning authentication errors.
You will see something like:

    Error: InvalidSignatureException / ExpiredToken

To refresh, simply exit the current session and restart:

    aws-runas -E <your-profile> ./start.sh

If you are running the gateway (start-gateway.sh), stop it first:

    ./stop.sh
    aws-runas -E <your-profile> ./start-gateway.sh

To check how long your current credentials have remaining:

    aws-runas -l <your-profile>

For longer sessions, configure your AWS role's MaxSessionDuration (up to 12h)
and set the appropriate duration in your aws-runas config (~/.aws/config):

    duration = 8h


## Troubleshooting

Container fails to start with "bind mount" errors
  The placeholder /tmp/placeholder* directories need to exist on the host.
  start.sh creates them automatically. If running docker-compose directly,
  create them manually: mkdir -p /tmp/placeholder1 /tmp/placeholder2 /tmp/placeholder3
  Or set valid WORKSPACE_FOLDER_* paths in .env.

Bedrock returns "Could not connect" or "Access Denied"
  - Confirm aws-runas injected credentials: echo $AWS_ACCESS_KEY_ID
  - Confirm the model is enabled in Bedrock console for your region
  - Confirm your role has bedrock:InvokeModel permission
  - Check AWS_DEFAULT_REGION matches where you enabled the model

Hermes can't see my kubeconfig
  - Confirm KUBECONFIG_PATH in .env points to an existing file (not a directory)
  - The mount is read-only — kubectl will read but not write the config
  - If your kubeconfig uses exec-based auth (e.g. aws eks get-token), the AWS
    credentials in the container need to have the right EKS permissions

Slack gateway connects but Hermes doesn't respond
  - Confirm both SLACK_BOT_TOKEN and SLACK_APP_TOKEN are set in .env
  - The app must have Socket Mode enabled in the Slack app settings
  - Ensure the bot has been added to the channel it needs to monitor
  - Check container logs: docker logs hermes-sre

Changes to .env don't take effect
  - Stop and restart the container: ./stop.sh && aws-runas -E <profile> ./start.sh
  - docker-compose caches environment at startup

Want to update to a newer version of hermes-agent?
  - Run ./rebuild.sh to force a full image rebuild with --no-cache
  - This will pull the latest hermes-agent from PyPI

Persisted data / starting fresh
  - Hermes memory, skills, and config live in the hermes-data Docker volume
  - To wipe and start clean: docker volume rm hermes-sre_hermes-data
  - Then re-run ./setup.sh to reinitialise the config
