# Budget for cost control
resource "azurerm_consumption_budget_resource_group" "budget" {
  name              = "budget-${var.project}-monthly"
  resource_group_id = azurerm_resource_group.rg.id

  amount     = var.budget_amount
  time_grain = "Monthly"

  time_period {
    start_date = formatdate("YYYY-MM-01'T'00:00:00'Z'", timestamp())
    # No end date - runs indefinitely
  }

  # Alert at 40% of budget
  notification {
    enabled   = true
    threshold = 40
    operator  = "GreaterThan"

    contact_emails = [
      var.owner_email
    ]
  }

  # Alert at 80% of budget
  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    threshold_type = "Actual"

    contact_emails = [
      var.owner_email
    ]
  }

  # Alert at 100% of budget
  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    threshold_type = "Actual"

    contact_emails = [
      var.owner_email
    ]
  }

  # Alert at 120% (overspend warning)
  notification {
    enabled        = true
    threshold      = 120
    operator       = "GreaterThan"
    threshold_type = "Actual"

    contact_emails = [
      var.owner_email
    ]
  }

  lifecycle {
    ignore_changes = [
      time_period[0].start_date  # Don't update on every apply
    ]
  }
}
