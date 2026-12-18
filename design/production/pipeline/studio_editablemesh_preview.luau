--!strict
-- Run in Roblox Studio (Edit data model, via the Studio MCP execute tool or the command bar)
-- in an ISOLATED, unsaved test place. Verified 2026-12-14 with the crystal fox test.
--
-- Rebuilds meshes exported by blender_palette_export.py as MeshParts using EditableMesh,
-- so an asset can be inspected in the real Roblox renderer without uploading it.
-- Serve the JSON folder on localhost only, e.g.:
--   python -m http.server 34874 --bind 127.0.0.1 --directory <folder with the json>
--
-- Limits (preview only, not a production path):
--   * Vertex colours only: no textures, no SurfaceAppearance, no emissive.
--   * Parts created this way are not saved/published assets; real assets still go through the Importer.

local HttpService = game:GetService("HttpService")
local AssetService = game:GetService("AssetService")

local URL = "http://127.0.0.1:34874/preview_mesh.json"
local SCALE = 1.6 -- Blender metres -> studs at pet size (fox: 1.88 m -> ~3 studs)

local data = HttpService:JSONDecode(HttpService:GetAsync(URL, true))
local old = workspace:FindFirstChild("ImportPreview")
if old then
	old:Destroy()
end
local model = Instance.new("Model")
model.Name = "ImportPreview"

local report = {}
for name, m in data do
	local em = AssetService:CreateEditableMesh({})
	local ids = {}
	for i, v in m.verts do
		ids[i] = em:AddVertex(Vector3.new(v[1], v[2], v[3]))
	end
	local colorIds: { [string]: number } = {}
	for i, t in m.tris do
		local face = em:AddTriangle(ids[t[1] + 1], ids[t[2] + 1], ids[t[3] + 1])
		local c = m.colors[i]
		local key = table.concat(c, ",")
		local cid = colorIds[key]
		if not cid then
			cid = em:AddColor(Color3.new(c[1], c[2], c[3]), 1)
			colorIds[key] = cid
		end
		em:SetFaceColors(face, { cid, cid, cid })
	end
	local ok, part = pcall(AssetService.CreateMeshPartAsync, AssetService, Content.fromObject(em))
	if ok then
		part.Name = name
		part.Anchored = true
		-- The created part keeps the authored offsets; leave its CFrame at the origin.
		-- (Moving each part to its own bounding-box centre doubled the offsets in testing.)
		part.CFrame = CFrame.new()
		part.Parent = model
		table.insert(report, name .. " ok")
	else
		table.insert(report, name .. " FAILED: " .. tostring(part))
	end
end
model.Parent = workspace

-- Face Roblox forward (-Z): see the axis note in blender_palette_export.py.
model.WorldPivot = CFrame.new()
model:ScaleTo(SCALE)
model:PivotTo(CFrame.Angles(0, math.pi, 0))
local cf, size = model:GetBoundingBox()
model:PivotTo(model:GetPivot() + Vector3.new(0, -(cf.Position.Y - size.Y / 2), 0)) -- stand on y = 0
return table.concat(report, "\n")
