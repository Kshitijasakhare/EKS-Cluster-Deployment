data "aws_availability_zones" "az" {
  state = "available"
}
resource "aws_vpc" "vpc1" {
  cidr_block = "10.0.0.0/16"
  tags = {
    Name = "vpc1"
  }
}
resource "aws_subnet" "sub1" {
  cidr_block              = "10.0.0.0/24"
  vpc_id                  = aws_vpc.vpc1.id
  availability_zone        = data.aws_availability_zones.az.names[0]
  map_public_ip_on_launch = true
  tags = {
    Name = "sub1"
  }
}
resource "aws_subnet" "sub2" {
  cidr_block        = "10.0.1.0/24"
  vpc_id            = aws_vpc.vpc1.id
  availability_zone = data.aws_availability_zones.az.names[1]
  map_public_ip_on_launch = true
  tags              = { Name = "sub2" }
}
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.vpc1.id
  tags = {
    Name = "igw"
  }
}
resource "aws_route_table" "rt" {
  vpc_id = aws_vpc.vpc1.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = {
    Name = "rt"
  }
}
resource "aws_route_table_association" "rta1" {
  subnet_id     = aws_subnet.sub1.id
  route_table_id = aws_route_table.rt.id
}
resource "aws_route_table_association" "rta2" {
  subnet_id     = aws_subnet.sub2.id
  route_table_id = aws_route_table.rt.id
}
resource "aws_eks_cluster" "clus1" {

  name     = "my-eks-cluster"
  role_arn = aws_iam_role.example.arn

  vpc_config {
    subnet_ids = [
      aws_subnet.sub1.id,
      aws_subnet.sub2.id
    ]

    endpoint_public_access  = true
    endpoint_private_access = true
  }

  depends_on = [
    aws_iam_role_policy_attachment.example-AmazonEKSClusterPolicy,
    aws_iam_role_policy_attachment.example-AmazonEKSVPCResourceController
  ]
}
resource "aws_eks_node_group" "ng" {

  cluster_name    = aws_eks_cluster.clus1.name
  node_group_name = "my-worker-nodes"

  node_role_arn = aws_iam_role.worker.arn

  subnet_ids = [
    aws_subnet.sub1.id,
    aws_subnet.sub2.id
  ]

  instance_types = ["m7i-flex.large"]

  scaling_config {
    desired_size = 2
    min_size     = 1
    max_size     = 3
  }

  depends_on = [
    aws_iam_role_policy_attachment.AmazonEKSWorkerNodePolicy,
    aws_iam_role_policy_attachment.AmazonEKS_CNI_Policy,
    aws_iam_role_policy_attachment.AmazonEC2ContainerRegistryReadOnly
  ]
}
output "endpoint" {
  value = aws_eks_cluster.clus1.endpoint
}
