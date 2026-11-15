## Shared constants for the analyzer and the pruner — one definition, no
## drift between the two sides.
extends RefCounted

## Never exported regardless of analysis state — the analyzer excludes
## res://tools/ from its inventory, and this addon must not ship itself.
const ALWAYS_SKIP_PREFIXES := ["res://tools/", "res://addons/export_pipeline/"]

## Extension scripts loaded when the config has no "extensions" key.
const DEFAULT_EXTENSIONS := [
	"res://addons/export_pipeline/analyzer/ext/asset_registry.gd",
	"res://addons/export_pipeline/analyzer/ext/colored_folders.gd",
]

## Genuine navigation references by dimension ("2d"/"3d"). Deliberately NOT
## keyed off the servers: NavigationServer2D/3D sit in build_profile_gen's
## ESSENTIALS, and its API closure drags in classes like NavigationPolygon
## through mere method signatures (TileData.get_navigation_polygon), so the
## kept set cannot distinguish real use. These classes only appear when a
## project actually does navigation.
const NAV_CLASSES := {
	"NavigationAgent2D": "2d", "NavigationRegion2D": "2d", "NavigationLink2D": "2d",
	"NavigationObstacle2D": "2d", "NavigationPolygon": "2d",
	"NavigationPathQueryParameters2D": "2d", "NavigationPathQueryResult2D": "2d",
	"NavigationMeshSourceGeometryData2D": "2d",
	"NavigationAgent3D": "3d", "NavigationRegion3D": "3d", "NavigationLink3D": "3d",
	"NavigationObstacle3D": "3d", "NavigationMesh": "3d",
	"NavigationPathQueryParameters3D": "3d", "NavigationPathQueryResult3D": "3d",
	"NavigationMeshSourceGeometryData3D": "3d",
}

## Classes that exist only when advanced GUI is compiled in
## (scene/register_scene_types.cpp, #ifndef ADVANCED_GUI_DISABLED, as of 4.7).
const ADVANCED_GUI_CLASSES := [
	"AcceptDialog", "ConfirmationDialog", "FileDialog", "PopupMenu",
	"Tree", "TreeItem", "TextEdit", "CodeEdit", "SyntaxHighlighter",
	"CodeHighlighter", "MenuBar", "MenuButton", "OptionButton", "SpinBox",
	"ColorPicker", "ColorPickerButton", "RichTextLabel", "RichTextEffect",
	"CharFXTransform", "SubViewportContainer", "SplitContainer",
	"HSplitContainer", "VSplitContainer", "GraphElement", "GraphNode",
	"GraphFrame", "GraphEdit", "FoldableGroup", "FoldableContainer",
	"VirtualJoystick",
]

## Scene-side physics users that are not CollisionObject descendants but
## still talk to the physics servers (raycast/shapecast nodes cast queries,
## SoftBody3D is a MeshInstance3D, SpringArm3D shape-casts every frame).
const PHYSICS_2D_NODE_ROOTS := ["CollisionObject2D", "Joint2D", "RayCast2D", "ShapeCast2D"]
const PHYSICS_3D_NODE_ROOTS := ["CollisionObject3D", "Joint3D", "RayCast3D", "ShapeCast3D",
	"SpringArm3D", "SoftBody3D", "VehicleWheel3D"]


## The classes the engine registers only where 3D is built in (Godot 4.7.2's scene/register_scene_types.cpp, inside
## `#ifndef _3D_DISABLED`; made and checked by tools/only_with_3d.py <godot source>): the 3D nodes, and resources that
## are no Node3D at all — the primitive meshes (a 2D MultiMesh's QuadMesh!), the 3D materials, Curve3D, the shapes,
## Skin, World3D. A profile that kept one of these and still wrote disable_3d compiled an engine without it: the
## class list looked right, the template matched its profile, and every script naming the class failed to compile on
## the device (a 2D game's lamps drawn as a MultiMesh of QuadMesh, 2026-11-16).
const ONLY_WITH_3D := [
	"AimModifier3D", "AnimatableBody3D", "AnimatedSprite3D", "Area3D", "AreaLight3D",
	"ArrayOccluder3D", "AudioListener3D", "AudioStreamPlayer3D", "BaseMaterial3D", "BoneAttachment3D",
	"BoneConstraint3D", "BoneTwistDisperser3D", "BoxMesh", "BoxOccluder3D", "BoxShape3D", "CCDIK3D",
	"CPUParticles3D", "Camera3D", "CapsuleMesh", "CapsuleShape3D", "ChainIK3D", "CharacterBody3D",
	"CollisionObject3D", "CollisionPolygon3D", "CollisionShape3D", "ConcavePolygonShape3D",
	"ConeTwistJoint3D", "ConvertTransformModifier3D", "ConvexPolygonShape3D",
	"CopyTransformModifier3D", "Curve3D", "CylinderMesh", "CylinderShape3D", "Decal",
	"DirectionalLight3D", "FABRIK3D", "FogMaterial", "FogVolume", "GPUParticles3D",
	"GPUParticlesAttractor3D", "GPUParticlesAttractorBox3D", "GPUParticlesAttractorSphere3D",
	"GPUParticlesAttractorVectorField3D", "GPUParticlesCollision3D", "GPUParticlesCollisionBox3D",
	"GPUParticlesCollisionHeightField3D", "GPUParticlesCollisionSDF3D",
	"GPUParticlesCollisionSphere3D", "Generic6DOFJoint3D", "GeometryInstance3D", "HeightMapShape3D",
	"HingeJoint3D", "IKModifier3D", "ImporterMesh", "ImporterMeshInstance3D", "IterateIK3D",
	"JacobianIK3D", "Joint3D", "JointLimitation3D", "JointLimitationCone3D", "KinematicCollision3D",
	"Label3D", "Light3D", "LightmapGI", "LightmapGIData", "LightmapProbe", "Lightmapper",
	"LimitAngularVelocityModifier3D", "LookAtModifier3D", "Marker3D", "MeshInstance3D", "MeshLibrary",
	"ModifierBoneTarget3D", "MultiMeshInstance3D", "NavigationAgent3D", "NavigationLink3D",
	"NavigationMeshSourceGeometryData3D", "NavigationObstacle3D", "NavigationRegion3D", "Node3D",
	"Node3DGizmo", "ORMMaterial3D", "Occluder3D", "OccluderInstance3D", "OmniLight3D",
	"PanoramaSkyMaterial", "Path3D", "PathFollow3D", "PhysicalBone3D", "PhysicalBoneSimulator3D",
	"PhysicalSkyMaterial", "PhysicsBody3D", "PinJoint3D", "PlaneMesh", "PointMesh",
	"PolygonOccluder3D", "PrimitiveMesh", "PrismMesh", "ProceduralSkyMaterial", "QuadMesh",
	"QuadOccluder3D", "RayCast3D", "ReflectionProbe", "RemoteTransform3D", "RetargetModifier3D",
	"RibbonTrailMesh", "RigidBody3D", "RootMotionView", "SeparationRayShape3D", "Shape3D",
	"ShapeCast3D", "Skeleton3D", "SkeletonIK3D", "SkeletonModifier3D", "Skin", "SkinReference",
	"SliderJoint3D", "SoftBody3D", "SphereMesh", "SphereOccluder3D", "SphereShape3D", "SplineIK3D",
	"SpotLight3D", "SpringArm3D", "SpringBoneCollision3D", "SpringBoneCollisionCapsule3D",
	"SpringBoneCollisionPlane3D", "SpringBoneCollisionSphere3D", "SpringBoneSimulator3D", "Sprite3D",
	"SpriteBase3D", "StandardMaterial3D", "StaticBody3D", "TextMesh", "TorusMesh", "TubeTrailMesh",
	"TwoBoneIK3D", "VehicleBody3D", "VehicleWheel3D", "VisibleOnScreenEnabler3D",
	"VisibleOnScreenNotifier3D", "VisualInstance3D", "VoxelGI", "VoxelGIData", "World3D",
	"WorldBoundaryShape3D", "WorldEnvironment", "XRAnchor3D", "XRBodyModifier3D", "XRCamera3D",
	"XRController3D", "XRFaceModifier3D", "XRHandModifier3D", "XRNode3D", "XROrigin3D",
]


## "disabled_build_options" entries that would compile class c out of the
## engine — used by build_profile_gen to turn class evidence into subsystem
## evidence, and by export_pruner's stale-profile guard to catch content
## that started using a subsystem after the profile was generated.
static func class_disable_conflicts(c: String) -> PackedStringArray:
	var opts := PackedStringArray()
	if NAV_CLASSES.has(c):
		opts.append("disable_navigation_%s" % NAV_CLASSES[c])
	for adv in ADVANCED_GUI_CLASSES:
		if ClassDB.is_parent_class(c, adv):
			opts.append("disable_advanced_gui")
			break
	# Query/space-state classes (Physics*QueryParameters*, PhysicsDirectSpaceState*,
	# plus textual PhysicsServer references) are RefCounted, not CollisionObject
	# descendants — a raycast-query-only project uses physics with zero
	# collision nodes, so the name pattern must count as evidence too.
	var phys_2d := c.begins_with("Physics") and c.ends_with("2D")
	var phys_3d := c.begins_with("Physics") and c.ends_with("3D")
	for root in PHYSICS_2D_NODE_ROOTS:
		phys_2d = phys_2d or ClassDB.is_parent_class(c, root)
	for root in PHYSICS_3D_NODE_ROOTS:
		phys_3d = phys_3d or ClassDB.is_parent_class(c, root)
	if phys_2d:
		opts.append("disable_physics_2d")
	if phys_3d:
		opts.append("disable_physics_3d")
	if ONLY_WITH_3D.has(c) or ClassDB.is_parent_class(c, "Node3D") or ClassDB.is_parent_class(c, "VisualInstance3D"):
		opts.append("disable_3d")
	return opts


## Whether an export leaves `path` out: reported unused, under a skipped
## prefix, or vetoed by an extension. The pruner decides with it per file at
## export time; set_preset_exclusions.gd writes the same decision into a
## preset beforehand, so the two lists cannot drift apart.
static func skips(path: String, unused: Dictionary, prefixes: Array, extensions: Array) -> bool:
	if unused.has(path):
		return true
	for prefix in prefixes:
		if path.begins_with(String(prefix)):
			return true
	for e in extensions:
		if e.has_method("should_skip") and e.should_skip(path):
			return true
	return false
