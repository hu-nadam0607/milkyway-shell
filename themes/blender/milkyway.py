# milkyway-shell theme for Blender. Copy it to ~/.config/blender/<version>/scripts/startup/ and restart Blender.
#
# It paints the running Blender with the colours of the shell (palette.json) and does so again whenever they change.
# Your own theme stays the saved one: Preferences > Themes has a switch that brings it back, and so does choosing another
# theme there. Colours that carry a meaning (axes, keyframes, kinds of nodes) keep their hue.
import colorsys
import json
import os

import bpy

PALETTE = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "milkyway-shell/palette.json")
CHOICE = os.path.join(bpy.utils.user_resource("CONFIG"), "milkyway.json")
EVERY = 2.0         # seconds; one look at the date of a file

# A colour is a name of the palette, "name/percent" for transparency, "a+b:percent" for a mixture of two,
# or a pair of these for dark and light. "glow" and "glow2" are the accents for what is selected (see vivid).
WIDGET = {"outline": "line", "outline_sel": "accent", "inner": "raised", "inner_sel": "accent+bg:45", "item": "accent", "text": "fg", "text_sel": "fg"}
FIELD = {**WIDGET, "inner": "bg", "inner_sel": "selection", "item": "accent"}
CLEAR = {"outline": "line/0", "outline_sel": "accent/0", "inner": "panel/0", "inner_sel": "selection", "item": "muted", "text": "fg", "text_sel": "fg"}
WIDGETS = {
    "regular": WIDGET, "tool": {**WIDGET, "item": "fg"}, "toolbar_item": {**WIDGET, "item": "fg", "outline": "line/0"}, "radio": WIDGET,
    "text": {**FIELD, "item": "selection"}, "option": {**FIELD, "inner_sel": "accent", "item": "ink"}, "toggle": WIDGET, "num": {**FIELD, "item": "muted"},
    "numslider": {**FIELD, "item": "accent+bg:55"}, "box": {**WIDGET, "inner": "bg/45", "outline": "line/60"}, "curve": {**WIDGET, "inner": "bg", "item": "muted"},
    "menu": {**WIDGET, "item": "muted"}, "pulldown": {**CLEAR, "item": "muted"}, "menu_back": {**WIDGET, "inner": "panel", "item": "muted"},
    "pie_menu": {**WIDGET, "inner": "panel", "item": "accent"}, "tooltip": {**WIDGET, "inner": "raised"}, "menu_item": CLEAR,
    "scroll": {**CLEAR, "item": "faint", "outline": "line/0"}, "progress": {**FIELD, "item": "accent"}, "list_item": {**CLEAR, "item": "line"},
    "tab": {**CLEAR, "outline": "bg", "outline_sel": "line", "inner": "bg", "inner_sel": "raised", "item": "bg", "text": "muted"},
}
ROUND = 0.6

# Same in every editor that has them
SPACE = {"back": "panel", "header": "panel/85", "text": "soft", "text_hi": "fg"}
BACKS = {"topbar": "bg", "statusbar": "bg", "text_editor": "bg", "console": "bg", "info": "bg", "node_editor": "bg", "sequence_editor": "bg", "image_editor": "bg"}
SHARED = {
    "row_alternate": "fg/3", "vertex_select": "glow", "face_select": "glow/30", "edge_select": "glow", "keyframe_border": "bg", "keyframe_border_selected": "bg",
    "metadatabg": "bg", "metadatatext": "fg", "match": "accent", "selected_text": "selection", "cursor": "accent", "wire_edit": ("faint", "muted"), "vertex": ("bg", "fg"),
}

RULES = {
    "user_interface": {
        "widget_emboss": "bg/0", "link": "accent", "editor_border": "bg", "editor_outline": "line/60", "editor_outline_active": "accent/70", "widget_text_cursor": "accent",
        "panel_header": "raised", "panel_title": "fg", "panel_text": "soft", "panel_back": "raised+panel:45", "panel_sub_back": "bg/35", "panel_outline": "line/50",
        "panel_active": "accent", "transparent_checker_primary": "line", "transparent_checker_secondary": "raised",
        "axis_x": "red", "axis_y": "green", "axis_z": "blue", "axis_w": "yellow", "gizmo_hi": "fg", "gizmo_primary": "yellow", "gizmo_secondary": "cyan",
        "gizmo_view_align": "fg", "gizmo_a": "green", "gizmo_b": "red", "icon_scene": "soft", "icon_collection": "fg", "icon_object": "orange", "icon_object_data": "green",
        "icon_modifier": "blue", "icon_shading": "red", "icon_folder": "accent", "icon_autokey": "red",
    },
    "user_interface.wcol_state": {
        "error": "red/60", "warning": "yellow+bg:35", "info": "blue/45", "success": "green+bg:35", "inner_anim": "green+bg:55", "inner_anim_sel": "green+bg:35",
        "inner_key": "yellow+bg:55", "inner_key_sel": "yellow+bg:35", "inner_driven": "purple+bg:55", "inner_driven_sel": "purple+bg:35",
        "inner_overridden": "cyan+bg:55", "inner_overridden_sel": "cyan+bg:35", "inner_changed": "orange+bg:55", "inner_changed_sel": "orange+bg:35",
    },
    "regions.asset_shelf": {"back": "panel/92", "header_back": "bg"},
    "regions.channels": {"back": "bg", "text": "soft", "text_selected": "accent"},
    "regions.scrubbing": {"back": "bg", "text": "muted", "time_marker": "fg/50", "time_marker_selected": "accent"},
    "regions.sidebars": {"back": "panel/0", "tab_back": "bg/0"},
    "common.anim": {
        "playhead": "accent", "preview_range": "orange/30", "scene_strip_range": "bg/50", "channels": "accent+bg:60/50", "channels_sub": "accent+bg:75/50",
        "channel_group": "green+bg:75/40", "channel_group_active": "green+bg:50/40", "channel": "bg/60", "channel_selected": "accent/30",
        "keyframe": "soft", "keyframe_selected": "accent", "keyframe_generated": "faint", "keyframe_generated_selected": "accent+faint:50",
        "keyframe_moving_hold": "muted", "keyframe_moving_hold_selected": "accent", "long_key": "fg/12", "long_key_selected": "accent/55",
    },
    "common.curves": {"handle_vertex": ("bg", "fg"), "handle_vertex_select": "glow"},
    "view_3d.space.gradients": {"high_gradient": "raised", "gradient": "panel"},
    "view_3d": {
        "grid": "line/50", "grid_major": "line", "clipping_border_3d": "line", "wire": ("faint", "muted"), "gp_wire_edit": "muted/50", "gp_vertex": ("bg", "fg"),
        "gp_vertex_select": "glow", "text_grease_pencil": "green", "object_selected": "glow2", "object_active": "glow", "camera": "muted", "empty": "muted",
        "light": "yellow/50", "speaker": "muted", "edge_mode_select": "glow", "face_mode_select": "glow/30", "editmesh_active": "fg/25", "view_overlay": "fg",
        "transform": "fg", "camera_path": "muted", "camera_passepartout": "bg", "bone_pose": "blue", "bone_pose_active": "cyan", "bone_solid": "soft", "bundle_solid": "soft",
        "vertex_unreferenced": "red", "face": "fg/1", "normal": "cyan", "vertex_normal": "blue", "split_normal": "purple",
        "before_current_frame": "red", "after_current_frame": "green", "skin_root": "red",
    },
    "graph_editor": {"grid": "line/60", "vertex_active": "fg"},
    "nla_editor": {
        "grid": "line/60", "active_action": "accent/40", "active_action_unset": "accent/20", "strips": "raised", "strips_selected": "accent",
        "transition_strips": "blue+bg:75", "transition_strips_selected": "blue+bg:40", "meta_strips": "purple+bg:75", "meta_strips_selected": "purple+bg:40",
        "sound_strips": "cyan+bg:75", "sound_strips_selected": "cyan+bg:40", "tweak": "green", "tweak_duplicate": "red",
    },
    "dopesheet_editor": {
        "grid": "line/60", "summary": "accent/22", "anim_interpolation_linear": "green/80", "anim_interpolation_constant": "orange/80", "anim_interpolation_other": "cyan/70",
        "simulated_frames": "purple+bg:40",
    },
    "image_editor": {"grid": "line", "scope_back": "raised", "uv_shadow": "faint", "face": "fg/4", "editmesh_active": "fg/25", "wire_edit": "soft"},
    "sequence_editor": {
        "grid": "line/60", "movie_strip": "blue+bg:45", "movieclip_strip": "orange+bg:60", "image_strip": "purple+bg:50", "scene_strip": "muted+bg:30", "audio_strip": "green+bg:55",
        "effect_strip": "purple+bg:65", "transition_strip": "accent2+bg:40", "color_strip": "yellow+bg:55", "meta_strip": "green+bg:70", "mask_strip": "red+bg:55",
        "text_strip": "yellow+bg:65", "active_strip": "fg", "selected_strip": "accent", "preview_back": "bg", "text_strip_cursor": "accent",
    },
    "text_editor": {
        "line_numbers": "faint", "line_numbers_background": "panel", "syntax_builtin": "blue", "syntax_symbols": "soft", "syntax_special": "yellow", "syntax_preprocessor": "purple",
        "syntax_reserved": "accent", "syntax_comment": "muted", "syntax_string": "green", "syntax_numbers": "orange",
    },
    "node_editor": {
        "grid": "line/70", "node_outline": "line", "node_selected": "accent", "node_active": "fg", "wire": "bg", "wire_inner": "muted", "wire_select": "accent",
        "node_backdrop": "raised", "frame_node": "panel/80", "group_socket_node": "line", "converter_node": "blue+bg:62", "color_node": "yellow+bg:65", "group_node": "green+bg:72",
        "matte_node": "red+bg:72", "distor_node": "cyan+bg:70", "input_node": "red+bg:58", "output_node": "red+bg:78", "filter_node": "purple+bg:70", "vector_node": "accent2+bg:55",
        "texture_node": "orange+bg:62", "shader_node": "green+bg:58", "script_node": "cyan+bg:78", "geometry_node": "cyan+bg:58", "attribute_node": "blue+bg:78",
        "simulation_zone": "purple/18", "repeat_zone": "orange/18", "foreach_geometry_element_zone": "blue/18", "closure_zone": "yellow/18",
    },
    "outliner": {"match": "green+bg:55", "selected_highlight": "selection+bg:35", "active": "selection", "selected_object": "accent2", "active_object": "accent", "edited_object": "cyan/35"},
    "info": {
        "info_selected": "selection", "info_selected_text": "fg", "info_error_text": "fg", "info_warning_text": "fg", "info_info_text": "fg", "info_debug": "purple+bg:55",
        "info_debug_text": "fg", "info_property": "cyan+bg:65", "info_property_text": "fg", "info_operator": "blue+bg:65", "info_operator_text": "fg",
    },
    "console": {"line_output": "accent", "line_input": "fg", "line_info": "green", "line_error": "red", "select": "selection"},
    "clip_editor": {"grid": "line", "marker_outline": "bg", "marker": "yellow+bg:35", "active_marker": "fg", "selected_marker": "accent", "disabled_marker": "red+bg:40", "locked_marker": "muted",
                    "path_before": "red", "path_after": "blue"},
}


def vivid(h, spare):
    """The same hue, strong enough to be told from the grey of a mesh by day and night alike"""
    hue, _, sat = colorsys.rgb_to_hls(*(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)))
    if sat < 0.12:
        hue = spare                 # a grey wallpaper has no hue to offer
    return "#" + "".join(f"{round(c * 255):02X}" for c in colorsys.hls_to_rgb(hue, 0.55, 1.0))


def colour(rule, p):
    """The rule as (red, green, blue, alpha)"""
    if isinstance(rule, tuple):
        rule = rule[1 if p["light"] else 0]
    rule, _, alpha = rule.partition("/")
    first, _, second = rule.partition("+")
    c = [int(p[first][i:i + 2], 16) / 255 for i in (1, 3, 5)]
    if second:
        name, _, part = second.partition(":")
        k = int(part) / 100
        c = [a * (1 - k) + int(p[name][i:i + 2], 16) / 255 * k for a, i in zip(c, (1, 3, 5))]
    return (*c, int(alpha) / 100 if alpha else 1.0)


def assign(area, name, rule, p):
    prop = area.bl_rna.properties.get(name)         # versions of Blender differ in what they have
    if prop and prop.type == "FLOAT" and prop.is_array:
        setattr(area, name, colour(rule, p)[:prop.array_length])


def paint(p):
    p = {**p, "glow": vivid(p["accent"], 0.09), "glow2": vivid(p["accent2"], 0.05)}
    prefs = bpy.context.preferences
    theme, dirty = prefs.themes[0], prefs.is_dirty
    ui = theme.user_interface
    for name, rules in WIDGETS.items():
        widget = getattr(ui, "wcol_" + name, None)
        if widget:
            for part, rule in rules.items():
                assign(widget, part, rule, p)
            widget.show_shaded = False
            widget.roundness = 1.0 if name == "scroll" else ROUND
    ui.panel_roundness, ui.menu_shadow_fac, ui.icon_saturation = ROUND, 0.12 if p["light"] else 0.3, 0.7
    for prop in theme.bl_rna.properties:
        area = getattr(theme, prop.identifier, None)
        if prop.type != "POINTER" or area is None:
            continue
        if hasattr(area, "space"):
            for part, rule in {**SPACE, "back": BACKS.get(prop.identifier, "panel")}.items():
                assign(area.space, part, rule, p)
        for part, rule in SHARED.items():
            assign(area, part, rule, p)
    for path, rules in RULES.items():
        area = theme
        for step in path.split("."):
            area = getattr(area, step, None)
        if area:
            for part, rule in rules.items():
                assign(area, part, rule, p)
    theme.view_3d.space.gradients.background_type = "LINEAR"
    for window in bpy.context.window_manager.windows:
        for area in window.screen.areas:
            area.tag_redraw()
    prefs.is_dirty = dirty          # nothing of this is worth saving, and the saved theme remains the user's


# --- Following the shell ---
seen = {"time": None, "theme": None}


def following():
    try:
        with open(CHOICE, encoding="utf-8") as f:
            return bool(json.load(f).get("follow", True))
    except (OSError, ValueError, AttributeError):
        return True


def choose(on):
    seen["on"], seen["time"] = on, None
    with open(CHOICE, "w", encoding="utf-8") as f:
        json.dump({"follow": on}, f)


def look():
    """Paints if the shell has new colours"""
    if not seen.get("on"):
        return EVERY
    try:
        when = os.stat(PALETTE).st_mtime_ns
        chosen = bpy.context.preferences.themes[0].filepath
        if seen["time"] and chosen != seen["theme"]:
            choose(False)           # another theme was picked from the list
            return EVERY
        if when != seen["time"]:
            with open(PALETTE, encoding="utf-8") as f:
                p = json.load(f)
            paint(p)
            seen["time"], seen["theme"] = when, chosen
    except (OSError, ValueError, KeyError):
        pass                        # no shell, or it is just writing: the next look will tell
    return EVERY


class MILKYWAY_OT_follow(bpy.types.Operator):
    """Take the colours of the desktop, and follow them when they change"""
    bl_idname = "preferences.milkyway_follow"
    bl_label = "Follow Milkyway"
    bl_options = {"INTERNAL"}

    def execute(self, context):
        choose(not seen["on"])
        if seen["on"]:
            look()
            return {"FINISHED"}
        prefs = context.preferences
        own, dirty = prefs.themes[0].filepath, prefs.is_dirty
        if own and os.path.exists(own):
            bpy.ops.script.execute_preset(filepath=own, menu_idname="USERPREF_MT_interface_theme_presets")
        else:
            bpy.ops.preferences.reset_default_theme()
        prefs.is_dirty = dirty
        return {"FINISHED"}


def switch(self, context):
    on = seen.get("on", False)
    self.layout.operator("preferences.milkyway_follow", icon="CHECKBOX_HLT" if on else "CHECKBOX_DEHLT", depress=on)


def register():
    bpy.utils.register_class(MILKYWAY_OT_follow)
    bpy.types.USERPREF_PT_theme.append(switch)
    if not bpy.app.background:
        seen["on"] = following()
        look()
        bpy.app.timers.register(look, first_interval=EVERY, persistent=True)


def unregister():
    if bpy.app.timers.is_registered(look):
        bpy.app.timers.unregister(look)
    bpy.types.USERPREF_PT_theme.remove(switch)
    bpy.utils.unregister_class(MILKYWAY_OT_follow)
