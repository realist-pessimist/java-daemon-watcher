#!/usr/bin/env python3
"""Generate a professional macOS app icon for Java Daemon Watcher.

Follows Apple HIG:
- Superellipse (squircle) shape with transparent corners
- 824x824 shape on 1024x1024 canvas (100px padding)
- ~185px corner radius (continuous curvature)
- Drop shadow: 28px blur, 12px Y-offset, black 50%
- Top-lit gradient for depth

Renders at 4x (4096) and downscales for smooth anti-aliasing.
"""
from PIL import Image, ImageDraw, ImageFilter
import math
import os

RENDER_SCALE = 4  # Render at 4x for quality
BASE = 1024
RENDER_SIZE = BASE * RENDER_SCALE
ICON_DIR = "JavaDaemonWatcher/JavaDaemonWatcher/Assets.xcassets/AppIcon.appiconset"

SIZES = [
    ("icon_16.png", 16),
    ("icon_16@2x.png", 32),
    ("icon_32.png", 32),
    ("icon_32@2x.png", 64),
    ("icon_128.png", 128),
    ("icon_128@2x.png", 256),
    ("icon_256.png", 256),
    ("icon_256@2x.png", 512),
    ("icon_512.png", 512),
    ("icon_512@2x.png", 1024),
]

# All dimensions are at RENDER_SCALE
S = RENDER_SCALE  # shorthand
SHAPE_SIZE = 824 * S      # 824px at 1024 scale
PADDING = 100 * S          # 100px gutter
CENTER = RENDER_SIZE // 2
HALF_SHAPE = SHAPE_SIZE // 2

# Shadow specs (at base 1024, scaled up)
SHADOW_BLUR = 28 * S
SHADOW_Y_OFFSET = 12 * S
SHADOW_OPACITY = 0.50


def superellipse_points(cx, cy, a, b, n=5.0, num_points=720):
    """Generate points along a superellipse (Apple squircle, n≈5)."""
    points = []
    for i in range(num_points):
        theta = 2 * math.pi * i / num_points
        cos_t = math.cos(theta)
        sin_t = math.sin(theta)
        exp = 2.0 / n
        x = cx + a * (abs(cos_t) ** exp) * (1 if cos_t >= 0 else -1)
        y = cy + b * (abs(sin_t) ** exp) * (1 if sin_t >= 0 else -1)
        points.append((x, y))
    return points


def create_squircle_mask(size, cx, cy, half_w, half_h, n=5.0):
    """Create a white-on-black mask image of the squircle shape."""
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    pts = superellipse_points(cx, cy, half_w, half_h, n)
    draw.polygon(pts, fill=255)
    return mask


def create_gradient(size, top_color, bottom_color):
    """Create a vertical linear gradient image."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    for y in range(size):
        t = y / (size - 1)
        r = int(top_color[0] + t * (bottom_color[0] - top_color[0]))
        g = int(top_color[1] + t * (bottom_color[1] - top_color[1]))
        b = int(top_color[2] + t * (bottom_color[2] - top_color[2]))
        draw.line([(0, y), (size - 1, y)], fill=(r, g, b, 255))
    return img


def create_icon():
    # === Final compositing canvas (transparent) ===
    canvas = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))

    # === Squircle mask ===
    mask = create_squircle_mask(RENDER_SIZE, CENTER, CENTER, HALF_SHAPE, HALF_SHAPE)

    # === Drop shadow ===
    shadow_mask = create_squircle_mask(
        RENDER_SIZE, CENTER, CENTER + SHADOW_Y_OFFSET, HALF_SHAPE, HALF_SHAPE
    )
    # Blur the shadow
    shadow_mask = shadow_mask.filter(ImageFilter.GaussianBlur(radius=SHADOW_BLUR))
    # Create shadow image (black with variable alpha)
    shadow = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    shadow_alpha = shadow_mask.point(lambda p: int(p * SHADOW_OPACITY))
    shadow.putalpha(shadow_alpha)
    canvas = Image.alpha_composite(canvas, shadow)

    # === Background gradient (applied inside squircle) ===
    # Rich indigo gradient: top lighter, bottom darker
    top_color = (120, 119, 255)    # Bright indigo
    bottom_color = (55, 48, 163)   # Deep indigo-800
    gradient = create_gradient(RENDER_SIZE, top_color, bottom_color)

    # Apply squircle mask to gradient
    bg = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    bg.paste(gradient, mask=mask)
    canvas = Image.alpha_composite(canvas, bg)

    # === Subtle inner glow at top (simulates top lighting) ===
    glow = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow)
    glow_cx, glow_cy = CENTER, CENTER - HALF_SHAPE // 2
    max_r = int(HALF_SHAPE * 0.8)
    for r in range(max_r, 0, -4):
        alpha = int(20 * (1 - r / max_r) ** 2)
        glow_draw.ellipse(
            [glow_cx - r, glow_cy - r, glow_cx + r, glow_cy + r],
            fill=(200, 200, 255, alpha),
        )
    # Clip glow to squircle
    glow_clipped = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    glow_clipped.paste(glow, mask=mask)
    canvas = Image.alpha_composite(canvas, glow_clipped)

    # === Top edge highlight (thin bright line at top of shape) ===
    highlight = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    h_draw = ImageDraw.Draw(highlight)
    # Draw a slightly smaller squircle, subtract from original to get edge
    inner_mask = create_squircle_mask(
        RENDER_SIZE, CENTER, CENTER + 3 * S, HALF_SHAPE - 3 * S, HALF_SHAPE - 3 * S
    )
    # Top highlight: only top portion
    for y in range(CENTER - HALF_SHAPE, CENTER - HALF_SHAPE + 12 * S):
        t = (y - (CENTER - HALF_SHAPE)) / (12 * S)
        alpha = int(70 * (1 - t))
        outer_val = mask.getpixel((CENTER, y))
        inner_val = inner_mask.getpixel((CENTER, y))
        if outer_val > 0:
            h_draw.line([(PADDING, y), (RENDER_SIZE - PADDING, y)],
                        fill=(255, 255, 255, alpha))
    highlight_clipped = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    highlight_clipped.paste(highlight, mask=mask)
    canvas = Image.alpha_composite(canvas, highlight_clipped)

    # === Draw icon content (cup + eye) ===
    content = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(content)

    # Cup positioning (centered in the squircle)
    cup_cx = CENTER - 25 * S
    cup_cy = CENTER + 20 * S
    cup_color = (255, 255, 255, 240)
    cup_shadow_color = (40, 30, 120, 35)

    # Cup dimensions
    cup_top_hw = 190 * S   # half-width at top
    cup_bot_hw = 145 * S   # half-width at bottom
    cup_top_y = cup_cy - 195 * S
    cup_bot_y = cup_cy + 210 * S

    # --- Cup shadow (subtle, beneath cup) ---
    shadow_ellipse_img = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    se_draw = ImageDraw.Draw(shadow_ellipse_img)
    se_draw.ellipse(
        [
            cup_cx - cup_bot_hw - 15 * S,
            cup_bot_y - 10 * S,
            cup_cx + cup_bot_hw + 80 * S,
            cup_bot_y + 40 * S,
        ],
        fill=(0, 0, 0, 50),
    )
    shadow_ellipse_img = shadow_ellipse_img.filter(ImageFilter.GaussianBlur(radius=15 * S))
    content = Image.alpha_composite(content, shadow_ellipse_img)
    draw = ImageDraw.Draw(content)

    # --- Cup body (trapezoid with rounded bottom) ---
    body_pts = [
        (cup_cx - cup_top_hw, cup_top_y + 28 * S),
        (cup_cx + cup_top_hw, cup_top_y + 28 * S),
        (cup_cx + cup_bot_hw, cup_bot_y - 30 * S),
        (cup_cx - cup_bot_hw, cup_bot_y - 30 * S),
    ]
    draw.polygon(body_pts, fill=cup_color)

    # Rounded bottom
    draw.ellipse(
        [
            cup_cx - cup_bot_hw,
            cup_bot_y - 80 * S,
            cup_cx + cup_bot_hw,
            cup_bot_y + 15 * S,
        ],
        fill=cup_color,
    )

    # Cup rim (wider bar at top)
    rim_extra = 18 * S
    draw.rounded_rectangle(
        [
            cup_cx - cup_top_hw - rim_extra,
            cup_top_y,
            cup_cx + cup_top_hw + rim_extra,
            cup_top_y + 38 * S,
        ],
        radius=19 * S,
        fill=cup_color,
    )

    # --- Handle (C-shape via elliptical ring) ---
    handle_layer = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    h_draw = ImageDraw.Draw(handle_layer)

    handle_cx = cup_cx + cup_top_hw + 42 * S
    handle_cy = cup_cy + 10 * S
    h_outer_rx, h_outer_ry = 90 * S, 115 * S
    h_inner_rx, h_inner_ry = 48 * S, 68 * S

    h_draw.ellipse(
        [handle_cx - h_outer_rx, handle_cy - h_outer_ry,
         handle_cx + h_outer_rx, handle_cy + h_outer_ry],
        fill=cup_color,
    )
    h_draw.ellipse(
        [handle_cx - h_inner_rx, handle_cy - h_inner_ry,
         handle_cx + h_inner_rx, handle_cy + h_inner_ry],
        fill=(0, 0, 0, 0),
    )
    # Cut left side up to cup body edge
    avg_cup_right = cup_cx + (cup_top_hw + cup_bot_hw) // 2
    h_draw.rectangle([0, 0, avg_cup_right, RENDER_SIZE], fill=(0, 0, 0, 0))

    content = Image.alpha_composite(content, handle_layer)
    draw = ImageDraw.Draw(content)

    # --- Subtle cup inner gradient (depth) ---
    cup_inner = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    ci_draw = ImageDraw.Draw(cup_inner)
    # Very subtle dark gradient at bottom of cup for depth
    for y in range(cup_cy, cup_bot_y):
        t = (y - cup_cy) / (cup_bot_y - cup_cy)
        alpha = int(12 * t * t)
        ci_draw.line([(cup_cx - cup_bot_hw, y), (cup_cx + cup_bot_hw, y)],
                     fill=(80, 70, 180, alpha))

    # Create cup body mask to clip the inner gradient
    cup_mask = Image.new("L", (RENDER_SIZE, RENDER_SIZE), 0)
    cm_draw = ImageDraw.Draw(cup_mask)
    cm_draw.polygon(body_pts, fill=255)
    cm_draw.ellipse(
        [cup_cx - cup_bot_hw, cup_bot_y - 80 * S,
         cup_cx + cup_bot_hw, cup_bot_y + 15 * S],
        fill=255,
    )
    cup_inner_clipped = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    cup_inner_clipped.paste(cup_inner, mask=cup_mask)
    content = Image.alpha_composite(content, cup_inner_clipped)
    draw = ImageDraw.Draw(content)

    # --- Eye on cup (the "watcher") ---
    eye_cx = cup_cx
    eye_cy = cup_cy + 25 * S

    # Almond eye shape
    eye_hw = 72 * S
    eye_hh = 33 * S
    steps = 100

    eye_points = []
    for i in range(steps + 1):
        t = i / steps
        x = eye_cx - eye_hw + t * 2 * eye_hw
        y = eye_cy - eye_hh * math.sin(t * math.pi)
        eye_points.append((x, y))
    for i in range(steps, -1, -1):
        t = i / steps
        x = eye_cx - eye_hw + t * 2 * eye_hw
        y = eye_cy + eye_hh * math.sin(t * math.pi)
        eye_points.append((x, y))

    # Eye background (matches background gradient color)
    draw.polygon(eye_points, fill=(75, 65, 200, 200))

    # Iris
    iris_r = 28 * S
    draw.ellipse(
        [eye_cx - iris_r, eye_cy - iris_r, eye_cx + iris_r, eye_cy + iris_r],
        fill=(56, 189, 248, 255),  # sky-400
    )

    # Pupil
    pupil_r = 13 * S
    draw.ellipse(
        [eye_cx - pupil_r, eye_cy - pupil_r, eye_cx + pupil_r, eye_cy + pupil_r],
        fill=(15, 23, 42, 255),
    )

    # Light reflections
    ref1_r = 6 * S
    ref1_x, ref1_y = eye_cx + 7 * S, eye_cy - 8 * S
    draw.ellipse(
        [ref1_x - ref1_r, ref1_y - ref1_r, ref1_x + ref1_r, ref1_y + ref1_r],
        fill=(255, 255, 255, 240),
    )
    ref2_r = 3 * S
    ref2_x, ref2_y = eye_cx - 5 * S, eye_cy + 5 * S
    draw.ellipse(
        [ref2_x - ref2_r, ref2_y - ref2_r, ref2_x + ref2_r, ref2_y + ref2_r],
        fill=(255, 255, 255, 160),
    )

    # --- Steam (two elegant wisps) ---
    for offset_x, phase in [(-35 * S, 0), (35 * S, 0.5)]:
        steam_pts = []
        num_steam = 50
        for i in range(num_steam):
            t = i / (num_steam - 1)
            x = cup_cx + offset_x + 18 * S * math.sin(t * 2.2 * math.pi + phase)
            y = cup_top_y - 10 * S - t * 120 * S
            steam_pts.append((x, y))
        for j in range(len(steam_pts) - 1):
            fade = 1.0 - (j / len(steam_pts))
            alpha = int(60 * fade * fade)
            width = max(1, int(4 * S * fade))
            draw.line(
                [steam_pts[j], steam_pts[j + 1]],
                fill=(255, 255, 255, alpha),
                width=width,
            )

    # Clip content to squircle
    content_clipped = Image.new("RGBA", (RENDER_SIZE, RENDER_SIZE), (0, 0, 0, 0))
    content_clipped.paste(content, mask=mask)
    canvas = Image.alpha_composite(canvas, content_clipped)

    # === Downscale to 1024 ===
    final = canvas.resize((BASE, BASE), Image.LANCZOS)
    return final


def main():
    print("Generating professional macOS icon...")
    icon = create_icon()

    os.makedirs(ICON_DIR, exist_ok=True)
    for filename, size in SIZES:
        resized = icon.resize((size, size), Image.LANCZOS)
        path = os.path.join(ICON_DIR, filename)
        resized.save(path, "PNG")
        print(f"  {filename} ({size}x{size})")

    print("Done!")


if __name__ == "__main__":
    main()
