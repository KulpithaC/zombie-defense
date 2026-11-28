--!strict
-- LowPollyTree mesh layout from Simulator Assets by BlizV3 (Creator Store 13418164648).
-- References only the reviewed, untextured tree and rock meshes.
local Foliage = {}
local parts = table.freeze({
	{ Id = "13387282337", Position = Vector3.new(-.124, 9.552, .935) },
	{ Id = "13387282257", Position = Vector3.new(4.111, 18.737, 4.159) },
	{ Id = "13387282260", Position = Vector3.new(-5.249, 18.620, 4.160) },
	{ Id = "13387282256", Position = Vector3.new(4.468, 19.512, -4.582) },
	{ Id = "13387282259", Position = Vector3.new(-3.779, 19.650, -4.814) },
	{ Id = "13387282262", Position = Vector3.new(.130, 22.260, .659) },
})

function Foliage.place(parent: Instance, position: Vector3, yaw: number, height: number, leaves: Color3)
	local tree = Instance.new("Model")
	tree.Name = "WoodlandTree"
	local scale = height / 26.73
	local pivot = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
	for index, settings in parts do
		local part = Instance.new("Part")
		part.Name = if index == 1 then "Trunk" else "Canopy"
		part.Size = Vector3.one
		part.CFrame = pivot * CFrame.new(settings.Position * scale) * CFrame.Angles(0, 0.5181, 0)
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.Color = if index == 1 then Color3.fromRGB(113, 88, 66) else leaves
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = "rbxassetid://" .. settings.Id
		mesh.Scale = Vector3.one * (0.0319235 * scale)
		mesh.Parent = part
		part.Parent = tree
	end
	tree.Parent = parent
end

function Foliage.shapeRock(part: Part, small: boolean)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = if small then "rbxassetid://13365275434" else "rbxassetid://13365275435"
	local bounds = if small then Vector3.new(392.198, 372.478, 352.176) else Vector3.new(589.257, 522.885, 519.729)
	mesh.Scale = part.Size / bounds
	mesh.Parent = part
end

return table.freeze(Foliage)
