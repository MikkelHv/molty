# Start når du har brug for den i arbejdstid
az vm start --resource-group rg-moltbot-prod --name vm-moltbot

# Stop hvis du ikke skal bruge den om aftenen
az vm deallocate --resource-group rg-moltbot-prod --name vm-moltbot