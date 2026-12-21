variable "node_count" {
  description = "Number of disposable HTTP nodes"
  type        = number
  default     = 2

  validation {
    condition     = var.node_count >= 1 && var.node_count <= 3 && floor(var.node_count) == var.node_count
    error_message = "Use an integer between 1 and 3."
  }
}
