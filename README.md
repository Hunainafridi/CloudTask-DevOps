# CloudTask-DevOps

A lightweight three-tier cloud application deployed on
AWS EC2 using Docker and DevOps engineering practices.

## Author

Hunain Afridi

## Technology Stack

- AWS EC2
- Ubuntu Linux
- Docker
- Docker Compose
- Python
- Flask
- Gunicorn
- PostgreSQL
- Nginx
- Bash Scripting
- Cron
- Git and GitHub
- GitHub Actions

## System Architecture

```mermaid
graph TD
    A[Client Browser] --> B[Nginx Reverse Proxy]
    B --> C[Flask Backend]
    C --> D[PostgreSQL Database]
    D --> E[Persistent Docker Volume]
    F[Cron Scheduler] --> G[Database Backup]
    F --> H[Infrastructure Monitoring]
    G --> D
```

## Features

- Task management dashboard
- REST API
- Three-tier container architecture
- Custom Docker bridge network
- Persistent database storage
- Container health checks
- Automatic container restart
- Resource optimization
- Database backup and recovery scripts
- Infrastructure health monitoring
- Scheduled cron automation
- GitHub Actions CI configuration

## Project Structure

```text
CloudTask-DevOps/
├── .github/
│   └── workflows/
│       └── ci-cd.yml
├── backend/
│   ├── app.py
│   ├── Dockerfile
│   ├── requirements.txt
│   ├── templates/
│   └── static/
├── database/
│   └── init.sql
├── nginx/
│   └── nginx.conf
├── scripts/
│   ├── backup.sh
│   ├── restore.sh
│   └── health-check.sh
├── docker-compose.yml
├── .env.example
├── .gitignore
└── README.md
```

## Installation

Copy the environment configuration:

```bash
cp .env.example .env
```

Set a unique database password in .env.

Start the application:

```bash
docker compose up -d --build
```

Verify deployment:

```bash
docker compose ps
curl http://localhost/health
```

## Infrastructure Automation

Database backup:

```bash
./scripts/backup.sh
```

Database recovery:

```bash
./scripts/restore.sh backups/BACKUP_FILE.sql.gz
```

Infrastructure monitoring:

```bash
./scripts/health-check.sh
```

## Resource Optimization

Designed for a small AWS EC2 instance.

| Container | Memory Limit | Observed Usage |
|-----------|--------------|----------------|
| Flask | 128 MiB | 32.80 MiB |
| PostgreSQL | 256 MiB | 38.73 MiB |
| Nginx | 64 MiB | 5.02 MiB |
| Total | 448 MiB | 76.55 MiB |

Observed container memory usage was approximately
8.43 percent of physical server RAM at idle/light load.

## Automation Schedule

- Database backup: Daily at 2 AM UTC
- Infrastructure monitoring: Every 5 minutes
- Backup retention: Approximately 7 days

## Security

- Environment credentials excluded from Git
- Database ports not publicly exposed
- Non-root Flask container
- Restricted backup file permissions
- HTTP access should be restricted to trusted clients

## Future Improvements

- Automated continuous deployment
- AWS S3 off-site backups
- AWS IAM integration
- HTTPS and SSL/TLS
- User authentication
- Terraform Infrastructure as Code
- Prometheus and Grafana

## Project Purpose

Demonstrate practical DevOps engineering skills,
cloud infrastructure, containerization, automation,
networking, monitoring and continuous integration.


## Project Achievements

- Three-tier application deployed on AWS EC2.
- Automated CI/CD using GitHub Actions.
- Docker images published to GitHub Container Registry.
- AWS authentication using IAM and GitHub OIDC.
- Remote deployment using AWS Systems Manager.
- PostgreSQL persistent database storage.
- Encrypted AWS S3 database backups.
- Successful disaster recovery with all 3 records restored.
- CloudWatch infrastructure monitoring and SNS notifications.
- Automated health checks using Bash and Cron.
- Trivy container vulnerability scanning.
- Eight Bash scripts successfully syntax-validated.

## Infrastructure Verification

| Metric | Verified Result |
|---|---|
| Infrastructure Audit | PASSED |
| Failed Audit Checks | 0 |
| Container Memory Usage | 49.36 MiB |
| Available Server RAM | 503 MiB |
| Root Disk Usage | 46% |
| S3 Disaster Recovery | PASSED |
| Restored Records | 3/3 |
| Application Health | Healthy |

## Security and Limitations

The standalone Trivy workflow has passed.
Production security gate enforcement requires final validation.
Automatic application rollback is implemented but requires testing.
This project is a DevOps learning and portfolio environment.

## Author

**Hunain Afridi**

Cloud & DevOps Engineering

GitHub: https://github.com/Hunainafridi

