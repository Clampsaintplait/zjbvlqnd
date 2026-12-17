--!strict
local Kit = {}

function Kit.model(parent: Instance, name: string, fracture: boolean?): Model
	local model = Instance.new("Model")
	model.Name = name
	if fracture then
		model:AddTag("Fracture")
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end
	model.Parent = parent
	return model
end

function Kit.part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	solid: boolean?,
	fracture: boolean?,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = p.CanCollide or fracture == true or parent:HasTag("Fracture")
	p.CastShadow = size.X * size.Y * size.Z > 0.26 and material ~= Enum.Material.Neon
	if fracture then
		p:AddTag("Fracture")
	end
	p.Parent = parent
	return p
end

function Kit.beam(
	parent: Instance,
	name: string,
	a: Vector3,
	b: Vector3,
	width: number,
	depth: number,
	color: Color3,
	material: Enum.Material,
	solid: boolean?,
	fracture: boolean?
): Part
	local cf = CFrame.lookAt(
		a:Lerp(b, 0.5),
		b,
		if math.abs((b - a).Unit.Y) > 0.99 then Vector3.zAxis else Vector3.yAxis
	) * CFrame.Angles(-math.pi / 2, 0, 0)
	return Kit.part(parent, name, Vector3.new(width, (b - a).Magnitude, depth), cf, color, material, solid, fracture)
end

function Kit.light(parent: BasePart, color: Color3, range: number, brightness: number)
	local p = Instance.new("PointLight")
	p.Range = range
	p.Color = color
	p.Brightness = brightness
	p.Shadows = false
	p:SetAttribute("Glow", brightness)
	p:AddTag("Lamp")
	p.Parent = parent
end
return Kit
