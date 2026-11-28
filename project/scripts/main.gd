extends Node3D

const WorldGenerator = preload("res://scripts/world_generator.gd")
const GenesisSpatial = preload("res://scripts/core/genesis_spatial.gd")

@export var world_size: float = 256.0
@export_range(32, 512, 1) var terrain_resolution: int = 128
@export_range(100, 20000, 100) var vegetation_attempts: int = 4200

var current_seed: int = 20261128
var world_root: Node3D
var seed_input: LineEdit
var status_label: Label
var metrics_label: Label
var generation_ms: float = 0.0
var generated_trees: int = 0
var generated_river_cells: int = 0
var generated_environment: Dictionary = {}
var metrics_timer: float = 0.0


func _ready() -> void:
    _create_environment()
    _create_camera()
    _create_lighting()
    _create_ui()
    _generate_world(current_seed)


func _process(delta: float) -> void:
    metrics_timer += delta
    if metrics_timer >= 0.5:
        metrics_timer = 0.0
        _refresh_metrics()


func _create_environment() -> void:
    var world_environment := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC

    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.18, 0.34, 0.53)
    sky_material.sky_horizon_color = Color(0.67, 0.76, 0.82)
    sky_material.ground_bottom_color = Color(0.12, 0.14, 0.12)
    sky_material.ground_horizon_color = Color(0.48, 0.53, 0.48)
    sky_material.sun_angle_max = 25.0
    sky.sky_material = sky_material
    environment.sky = sky
    world_environment.environment = environment
    add_child(world_environment)


func _create_camera() -> void:
    var camera := Camera3D.new()
    camera.position = Vector3(0.0, 105.0, 145.0)
    camera.fov = 55.0
    camera.current = true
    add_child(camera)
    camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)


func _create_lighting() -> void:
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)


func _create_ui() -> void:
    var canvas := CanvasLayer.new()
    add_child(canvas)

    var panel := PanelContainer.new()
    panel.position = Vector2(16.0, 16.0)
    panel.custom_minimum_size = Vector2(340.0, 0.0)
    canvas.add_child(panel)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 7)
    panel.add_child(layout)

    var title := Label.new()
    title.text = "GENESIS | TERRAIN & HYDROLOGY M002.1"
    title.add_theme_font_size_override("font_size", 16)
    layout.add_child(title)

    var description := Label.new()
    description.text = "Continuous river channels • stable water surface • deterministic vegetation"
    description.add_theme_font_size_override("font_size", 11)
    layout.add_child(description)

    var seed_row := HBoxContainer.new()
    layout.add_child(seed_row)

    seed_input = LineEdit.new()
    seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    seed_input.text = str(current_seed)
    seed_input.placeholder_text = "World seed"
    seed_input.text_submitted.connect(_on_seed_submitted)
    seed_row.add_child(seed_input)

    var generate_button := Button.new()
    generate_button.text = "Generate"
    generate_button.pressed.connect(_on_generate_pressed)
    seed_row.add_child(generate_button)

    status_label = Label.new()
    status_label.text = "Initializing..."
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layout.add_child(status_label)

    var separator := HSeparator.new()
    layout.add_child(separator)

    metrics_label = Label.new()
    metrics_label.text = "Collecting metrics..."
    metrics_label.add_theme_font_size_override("font_size", 12)
    layout.add_child(metrics_label)

    var hint := Label.new()
    hint.text = "Change the seed and press Generate to reproduce another world."
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.add_theme_font_size_override("font_size", 10)
    layout.add_child(hint)


func _on_generate_pressed() -> void:
    _generate_from_input()


func _on_seed_submitted(_text: String) -> void:
    _generate_from_input()


func _generate_from_input() -> void:
    var parsed := seed_input.text.strip_edges().to_int()
    if seed_input.text.strip_edges().is_empty():
        status_label.text = "Enter an integer seed."
        return
    current_seed = parsed
    _generate_world(current_seed)


func _generate_world(seed_value: int) -> void:
    if is_instance_valid(world_root):
        world_root.queue_free()

    world_root = Node3D.new()
    world_root.name = "GeneratedWorld"
    add_child(world_root)

    status_label.text = "Generating terrain and vegetation..."
    var started := Time.get_ticks_usec()

    var half_world := world_size * 0.5
    var spatial = GenesisSpatial.new(
        Vector2(-half_world, -half_world),
        Vector2(world_size, world_size),
        Vector2i(terrain_resolution, terrain_resolution)
    )

    var result: Dictionary = WorldGenerator.generate(
        world_root,
        seed_value,
        {
            "world_size": world_size,
            "resolution": terrain_resolution,
            "vegetation_attempts": vegetation_attempts,
            "spatial": spatial
        }
    )

    if result.is_empty():
        status_label.text = "World generation failed. See the debugger."
        return

    generation_ms = float(Time.get_ticks_usec() - started) / 1000.0
    generated_environment = result.get("environment", {})
    generated_trees = int(result.get("tree_count", 0))
    generated_river_cells = int(result.get("river_cells", 0))
    status_label.text = "Seed: %d | Terrain: %d x %d m | Trees: %d | River cells: %d" % [
        seed_value,
        int(world_size),
        int(world_size),
        generated_trees,
        generated_river_cells
    ]
    _refresh_metrics()


func _refresh_metrics() -> void:
    if not is_instance_valid(metrics_label):
        return

    var fps := Engine.get_frames_per_second()
    var frame_ms := 1000.0 / maxf(float(fps), 0.001)
    var memory_mb := float(Performance.get_monitor(Performance.MEMORY_STATIC)) / (1024.0 * 1024.0)
    var objects := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
    var primitives := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

    metrics_label.text = (
        "FPS: %d  |  Frame: %.2f ms\n" % [fps, frame_ms]
        + "Generation: %.2f ms\n" % generation_ms
        + "Trees: %d  |  River cells: %d\n" % [generated_trees, generated_river_cells]
        + "Render objects: %d\n" % objects
        + "Primitives/frame: %d\n" % primitives
        + "Godot static memory: %.1f MiB" % memory_mb
    )
