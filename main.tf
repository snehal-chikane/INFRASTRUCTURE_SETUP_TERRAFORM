resource "aws_vpc" "myvpc" {
  cidr_block = var.cidr
}

resource "aws_subnet" "mysubnet1" {
  vpc_id                  = aws_vpc.myvpc.id
  availability_zone       = "us-east-2a"
  cidr_block              = var.sub1
  map_public_ip_on_launch = true
}

resource "aws_subnet" "mysubnet2" {
  vpc_id                  = aws_vpc.myvpc.id
  availability_zone       = "us-east-2b"
  cidr_block              = var.sub2
  map_public_ip_on_launch = true
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.myvpc.id
}

resource "aws_route_table" "myRT" {
  vpc_id = aws_vpc.myvpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
}

resource "aws_route_table_association" "myrta1" {
  subnet_id      = aws_subnet.mysubnet1.id
  route_table_id = aws_route_table.myRT.id
}

resource "aws_route_table_association" "myrta2" {
  subnet_id      = aws_subnet.mysubnet2.id
  route_table_id = aws_route_table.myRT.id
}

resource "aws_security_group" "sgw" {
  vpc_id      = aws_vpc.myvpc.id
  name_prefix = "websgw"

  ingress {
    description = "allow http from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]

  }

  ingress {
    description = "allow ssh from internet"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]

  }

  egress {
    description = "allow outbound access"
    from_port   = 0
    to_port     = 0
    protocol    = -1
    cidr_blocks = ["0.0.0.0/0"]
  }
}


resource "aws_s3_bucket" "mys3" {
  bucket = "snehalchikanes3-bucket-123"
}

resource "aws_instance" "webserv1" {
  ami                    = "ami-0f5fcdfbd140e4ab7"
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.mysubnet1.id
  vpc_security_group_ids = [aws_security_group.sgw.id]
  user_data              = file("userdata.sh")
}

resource "aws_instance" "webserv2" {
  ami                    = "ami-0f5fcdfbd140e4ab7"
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.mysubnet2.id
  vpc_security_group_ids = [aws_security_group.sgw.id]
  user_data              = file("userdata1.sh")
}

resource "aws_lb" "myLB" {
  name               = "myloadbalancer"
  load_balancer_type = "application"
  security_groups    = [aws_security_group.sgw.id]
  subnets            = [aws_subnet.mysubnet1.id, aws_subnet.mysubnet2.id]

  tags = {
    name = "webloadbalancer"
  }
}

resource "aws_lb_target_group" "mytargetgroup" {
  name     = "mytargetgroup"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.myvpc.id

  health_check {
    path = "/"
    port = "traffic-port"
  }
}

resource "aws_lb_target_group_attachment" "attach1" {
  target_group_arn = aws_lb_target_group.mytargetgroup.arn
  target_id        = aws_instance.webserv1.id
  port             = 80
}

resource "aws_lb_target_group_attachment" "attach2" {
  target_group_arn = aws_lb_target_group.mytargetgroup.arn
  target_id        = aws_instance.webserv2.id
  port             = 80
}

resource "aws_lb_listener" "listerner" {
  load_balancer_arn = aws_lb.myLB.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    target_group_arn = aws_lb_target_group.mytargetgroup.arn
    type             = "forward"
  }
}

output "loadbalancername" {
  value = aws_lb.myLB.dns_name
}





