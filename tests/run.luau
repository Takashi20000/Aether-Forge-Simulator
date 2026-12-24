--!strict
-- Runner dos testes puros pós-v263 (Lune): economia, ovos, roleta, rebirth e boosts.
local process = require("@lune/process")
local Harness = require("./harness")
local suiteEconomia = require("./economia.spec")
local suiteProcessReceipt = require("./processreceipt.spec")
local suiteF4 = require("./f4-auditoria.spec")
local suiteEconomiaV265 = require("./economia-v265.spec")
local suiteProbabilidadesV265 = require("./probabilidades-v265.spec")
local suiteJuiceV265 = require("./juice-v265.spec")

print("== Testes puros pós-v263 ==")
suiteEconomia(Harness)
suiteProcessReceipt(Harness)
suiteF4(Harness)
suiteEconomiaV265(Harness)
suiteProbabilidadesV265(Harness)
suiteJuiceV265(Harness)
process.exit(Harness.finalizar())
