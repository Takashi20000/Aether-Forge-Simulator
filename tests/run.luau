--!strict
-- Runner dos testes puros pós-v263 (Lune): economia, ovos, roleta, rebirth e boosts.
local process = require("@lune/process")
local Harness = require("./harness")
local suiteEconomia = require("./economia.spec")
local suiteProcessReceipt = require("./processreceipt.spec")
local suiteF4 = require("./f4-auditoria.spec")

print("== Testes puros pós-v263 ==")
suiteEconomia(Harness)
suiteProcessReceipt(Harness)
suiteF4(Harness)
process.exit(Harness.finalizar())
