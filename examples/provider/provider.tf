provider "relyance" {
  # The default is https://api.relyance.ai (US). For EU workspaces, set
  # endpoint = "https://api.eu1.relyance.ai" or use RELYANCE_ENDPOINT.
  client_id = var.relyance_client_id

  # One of client_secret / jwk_json (private_key_jwt):
  client_secret = var.relyance_client_secret
}
