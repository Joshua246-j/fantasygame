extends SceneTree
func _init():
    print("RENDER_METHOD=", ProjectSettings.get_setting("rendering/renderer/rendering_method"))
    print("PHYSICS_ENGINE=", ProjectSettings.get_setting("physics/3d/physics_engine"))
    print("ADAPTER=", RenderingServer.get_video_adapter_name())
    print("VENDOR=", RenderingServer.get_video_adapter_vendor())
    print("API_VER=", RenderingServer.get_video_adapter_api_version())
    quit(0)
