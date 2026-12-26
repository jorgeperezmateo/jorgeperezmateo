variable "location" {
  description = "Región de Azure donde se desplegarán los recursos"
  type        = string
  default     = "westeurope"
}

variable "resource_group_name" {
  description = "Nombre del grupo de recursos único del laboratorio"
  type        = string
  default     = "rg-lab-sysadmin-dev"
}

variable "admin_username" {
  description = "Usuario administrador de la máquina virtual Linux"
  type        = string
  default     = "sysadmin"
}

variable "ssh_public_key_path" {
  description = "Ruta local a tu clave pública SSH"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "allowed_ssh_ip" {
  description = "IP pública autorizada para SSH (formato x.x.x.x/32)"
  type        = string
}

variable "vm_size" {
  description = "Tamaño económico de la VM Linux"
  type        = string
  default     = "Standard_B1s"
}
