--!strict
-- Bootstrap dos controllers de gameplay: liga admin e portais sem tocar no init.client.
local AdminController = require(script.Parent.AdminController)
local PortalController = require(script.Parent.PortalController)

AdminController.iniciar()
PortalController.iniciar()
