-- From the checkout in the kit shell, review a trusted local pair with:
-- lune run tools/public_pair_preflight.luau build/publish-check/isolated-test-c00620abf812 --daily=on --checkout=off
-- Options describe advertised features only. They never change either place.
-- Exit 1 means blocked, exit 2 means invalid inputs. No publication path.
local process = require("@lune/process")
local serde = require("@lune/serde")
local audit = require("./public_pair_audit")
local directory, daily, checkout = table.unpack(process.args)
if #process.args ~= 3 or not (daily=="--daily=on" or daily=="--daily=off")
    or not (checkout=="--checkout=on" or checkout=="--checkout=off") then
    print("Usage: lune run tools/public_pair_preflight.luau PAIR_DIR --daily=on|off --checkout=on|off")
    process.exit(2)
end
local ok, report = pcall(audit.open, directory, {daily=daily=="--daily=on", checkout=checkout=="--checkout=on"})
if not ok then
    print("INVALID: check pair.json, roles, filenames, hashes and RBXL format. No approval.")
    process.exit(2)
end
report.nextStep = "Bind both SHA-256 values to serving and rollback writer inventory. Verify old writers drained, "
    .. "claim retention, real save/rejoin and a compatible two-place rollback. No live state checked."
print(serde.encode("json",report,true))
process.exit(1)
