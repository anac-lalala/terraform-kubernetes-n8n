output "alb_dns_name" {
  description = "Public DNS name of the Application Load Balancer."
  value       = aws_lb.public.dns_name
}

output "k3s_server_public_ip" {
  description = "Public IP of the K3s server node."
  value       = aws_instance.k3s_server.public_ip
}

output "k3s_worker_public_ip" {
  description = "Public IP of the K3s worker node."
  value       = aws_instance.k3s_worker.public_ip
}

output "ssh_command_k3s_server" {
  description = "SSH command to connect to the K3s server."
  value       = "ssh ubuntu@${aws_instance.k3s_server.public_ip}"
}

output "ssh_command_k3s_worker" {
  description = "SSH command to connect to the K3s worker."
  value       = "ssh ubuntu@${aws_instance.k3s_worker.public_ip}"
}

output "k3s_nodes_security_group_id" {
  description = "Security group shared by K3s nodes."
  value       = aws_security_group.sg_k3s_nodes.id
}
