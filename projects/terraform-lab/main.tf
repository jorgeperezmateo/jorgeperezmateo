locals {
  nodes = toset([for i in range(var.node_count) : "node${i + 1}"])
  compose = {
    name = "terraform-iac-lab"
    services = {
      for node in local.nodes : node => {
        image    = "nginx:1.30.9-alpine"
        networks = ["lab"]
        volumes  = ["./site/${node}/index.html:/usr/share/nginx/html/index.html:ro"]
      }
    }
    networks = {
      lab = { internal = true }
    }
  }
}

resource "local_file" "site" {
  for_each             = local.nodes
  filename             = "${path.module}/generated/site/${each.key}/index.html"
  content              = "<!doctype html><html lang=\"es\"><meta charset=\"utf-8\"><title>Terraform lab</title><h1>Nodo: ${each.key}</h1></html>\n"
  file_permission      = "0644"
  directory_permission = "0755"
}

resource "local_file" "compose" {
  filename             = "${path.module}/generated/compose.json"
  content              = jsonencode(local.compose)
  file_permission      = "0644"
  directory_permission = "0755"
}

output "nodes" {
  description = "Declared service names"
  value       = sort(tolist(local.nodes))
}

output "compose_manifest" {
  description = "Generated Compose manifest"
  value       = local_file.compose.filename
}
