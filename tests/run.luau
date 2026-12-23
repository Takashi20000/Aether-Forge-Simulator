--!strict
-- Runner dos testes puros pós-v263 (Lune): economia, ovos, roleta, rebirth e boosts.
local process = require("@lune/process")
local Harness = require("./harness")
local suiteEconomia = require("./economia.spec")

print("== Testes puros pós-v263 ==")
suiteEconomia(Harness)
process.exit(Harness.finalizar())
