# Architecture

## Overview

The application will run on AWS using ECS Fargate.

## Main Components

- VPC: AWS network.
- Availability Zones: Two AZs for availability.
- Application Load Balancer: Receives application traffic.
- ECS Fargate: Runs the Flask application.
- ECR: Stores Docker images.
- CloudWatch: Collects application logs.
- Terraform: Manages AWS infrastructure.

## Deployment

GitHub Actions builds the Docker image, pushes it to ECR and deploys it to ECS.
