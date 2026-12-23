# AWS Scalable Application Platform

## Project Overview

This project aims to design and implement a highly available, scalable and secure application platform using Amazon Web Services (AWS).

The infrastructure will be provisioned using Terraform, while the application will be containerised using Docker and deployed using Amazon ECS with AWS Fargate.

GitHub Actions will automate the application build, testing and deployment process.

## Business Problem

Small businesses running applications on individual servers can experience downtime, scalability limitations, manual deployments and limited infrastructure monitoring.

This project addresses these challenges by implementing a cloud-based application platform designed for improved availability, scalability, security and automation.

## Technology Stack

- AWS
- Terraform
- Docker
- Amazon ECS / Fargate
- Amazon ECR
- Application Load Balancer
- Python / Flask
- Git / GitHub
- GitHub Actions
- AWS IAM
- Amazon CloudWatch
- Linux / Bash

## Project Objectives

- Build a custom AWS network using Terraform.
- Deploy a containerised application using ECS Fargate.
- Distribute application traffic using an Application Load Balancer.
- Implement multi-AZ deployment and application auto scaling.
- Automate application deployment using GitHub Actions.
- Implement monitoring, logging and security controls.
- Document architecture, testing and cost considerations.

## Project Status

Currently in preparation and design phase.

## AWS Region

Europe (London) — eu-west-2

## Cost Management

This project is designed to minimise AWS costs. Infrastructure will be deployed only when required for testing and demonstrations, then destroyed when no longer needed.

## Disclaimer

This is an educational portfolio project demonstrating production-style cloud engineering practices. It is not intended to serve as a production-ready business platform without further security, reliability and operational validation.