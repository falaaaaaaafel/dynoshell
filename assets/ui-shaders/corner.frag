#version 440

// Draws one filled shape with an outline inside its edge: a rectangle whose
// corners are superellipses (power 2 is a circle, more is a squircle), or a
// notch, which hangs from its top edge with shoulders that curve outwards.
// Used by components/theme/SmoothRectangle.qml. After a change run
// scripts/build-shaders.sh, which writes corner.frag.qsb: that is what ships.
//
// The edge is anti-aliased from the distance to the outline, so it stays
// smooth at every size, scale and step of the Island's morph.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Exponent of the corners.
    float power;
    // How far the lower corners reach along the edges.
    float reach;
    // The same for the upper corners. Below zero: the size of the shoulders.
    float upper;
    float strokeWidth;
    // The item that is drawn on, and where the shape is in it.
    vec2 frame;
    vec4 box;
    // A gradient from one colour to the other in the direction of "along".
    vec4 fill;
    vec4 fillEnd;
    vec4 stroke;
    vec2 along;
};

// Distance from a superellipse of radius r around the origin, seen from its
// first quadrant: the value over the length of its slope, which is exact on
// the outline, where it matters.
float arc(vec2 q, float r) {
    vec2 a = pow(max(q, vec2(0.0001)), vec2(power - 1.0));
    float level = pow(a.x * q.x + a.y * q.y, 1.0 / power);
    vec2 slope = a / pow(max(level, 0.0001), power - 1.0);

    return (level - r) / max(length(slope), 0.0001);
}

// Distance from the outline: negative inside. Left and right are the same.
float outline(vec2 p) {
    vec2 size = box.zw;
    float side = abs(p.x - size.x * 0.5) - size.x * 0.5;
    float shoulder = -upper;

    // As high as the shoulders: what is outside the arc that joins the body
    // to the top edge.
    if (p.y < shoulder)
        return side < shoulder ? -arc(vec2(shoulder - side, shoulder - p.y), shoulder) : side;

    // The lower corners may start above the middle, never below it.
    bool lower = p.y > min(size.y * 0.5, size.y - reach);

    // Hanging from the top: there is no upper edge.
    if (!lower && upper <= 0.0)
        return side;

    float r = lower ? reach : upper;
    vec2 q = vec2(side, lower ? p.y - size.y : -p.y) + vec2(r);

    return q.x > 0.0 && q.y > 0.0 ? arc(q, r) : max(q.x, q.y) - r;
}

void main() {
    vec2 p = qt_TexCoord0 * frame - box.xy;
    float pixel = max(max(fwidth(p.x), fwidth(p.y)), 0.0001);
    float d = outline(p);

    float shape = clamp(0.5 - d / pixel, 0.0, 1.0);
    float inner = strokeWidth > 0.0 ? clamp(0.5 - (d + strokeWidth) / pixel, 0.0, 1.0) : 1.0;

    vec2 part = clamp(p / max(box.zw, vec2(0.0001)), 0.0, 1.0);
    vec4 body = mix(fill, fillEnd, dot(part, along));

    fragColor = mix(stroke, body, inner) * (shape * qt_Opacity);
}
