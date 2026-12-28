terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = "cloud-engineering-admin"
}

#VPC
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name      = "retailtrack-vpc"
    ManagedBy = "Terraform"
  }
}

#INTERNET GATEWAY
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "retailtrack-igw"
  }
}

#ROUTE TABLES
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "retailtrack-public-rt"
  }
}

#SUBNETS
resource "aws_subnet" "public_1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "eu-west-2a"
  map_public_ip_on_launch = true

  tags = {
    Name = "retailtrack-public-subnet-1"
  }
}


resource "aws_subnet" "public_2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "eu-west-2b"
  map_public_ip_on_launch = true

  tags = {
    Name = "retailtrack-public-subnet-2"
  }
}

#ROUTE TABLE ASSOCIATIONS
resource "aws_route_table_association" "public_1" {
  subnet_id      = aws_subnet.public_1.id
  route_table_id = aws_route_table.public.id
}
resource "aws_route_table_association" "public_2" {
  subnet_id      = aws_subnet.public_2.id
  route_table_id = aws_route_table.public.id
}


#SECURITY GROUP ALB
resource "aws_security_group" "alb" {
  name        = "retailtrack-alb-sg"
  description = "Allow http traffic to the ALB"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "retailtrack-alb-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "allow_http" {
  security_group_id = aws_security_group.alb.id
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = "80"
  to_port           = "80"
}

resource "aws_vpc_security_group_egress_rule" "egress_http" {
  security_group_id = aws_security_group.alb.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

#SECURITY GROUP ECS
resource "aws_security_group" "ecs" {
  name        = "retailtrack-ecs-sg"
  description = "Allow traffic from ALB to ECS"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "retailtrack-ecs-sg"
  }

}

resource "aws_vpc_security_group_ingress_rule" "alb_traffic" {
  security_group_id            = aws_security_group.ecs.id
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = "5000"
  to_port                      = "5000"
}

resource "aws_vpc_security_group_egress_rule" "ecs_egress" {
  security_group_id = aws_security_group.ecs.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

#APPLICATION LOAD BALANCER
resource "aws_lb" "main" {
  name               = "retailtrack-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = [aws_subnet.public_1.id, aws_subnet.public_2.id]

  tags = {
    Name = "retailtrack-alb"
  }
}

#ALB TARGET GROUP
resource "aws_lb_target_group" "app" {
  name        = "retailtrack-tg"
  port        = 5000
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"

  health_check {
    path                = "/health"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 300
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name = "retailtrack-tg"
  }
}

#ALB LISTENR
resource "aws_alb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

#ECS CLUSTER
resource "aws_ecs_cluster" "main" {
  name = "retailtrack-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }


  tags = {
    Name = "retailtrack-cluster"
  }
}

#CLOUDWATCH LOG GROUP
resource "aws_cloudwatch_log_group" "app" {
  name              = "/ecs/retailtrack"
  retention_in_days = 7

  tags = {
    Name = "retailtrack-logs"
  }

}

#IAM ROLE FOR ECS
resource "aws_iam_role" "ecs_task_execution" {
  name = "retailtrack-ecs-task-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  tags = {
    Name = "retailtrack-ecs-task-execution-role"
  }
}

resource "aws_iam_role_policy_attachment" "ecs_task_execution" {
  role       = aws_iam_role.ecs_task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

#ECS TASK DEFINITION
resource "aws_ecs_task_definition" "app" {
  family                   = "retailtrack-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"

  execution_role_arn = aws_iam_role.ecs_task_execution.arn

  container_definitions = jsonencode([
    {
      name      = "retailtrack"
      image     = "229128716316.dkr.ecr.eu-west-2.amazonaws.com/retailtrack:1.0"
      essential = true

      portMappings = [
        {
          containerPort = 5000
          protocol      = "tcp"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.app.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "retailtrack"
        }
      }
    }
  ])

  tags = {
    Name = "retailtrack-task"
  }
}

#ECS SERVICE 
resource "aws_ecs_service" "app" {
  name            = "retailtrack-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.app.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  lifecycle {
    ignore_changes = [task_definition]
  }

  network_configuration {
    subnets = [
      aws_subnet.public_1.id,
      aws_subnet.public_2.id
    ]

    security_groups  = [aws_security_group.ecs.id]
    assign_public_ip = true
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.app.arn
    container_name   = "retailtrack"
    container_port   = 5000
  }

  depends_on = [aws_alb_listener.http]

  tags = {
    Name = "retailtrack-service"
  }

}
  