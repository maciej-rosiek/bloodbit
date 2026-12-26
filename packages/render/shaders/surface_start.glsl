// What a look reads and sets. The names are those of Godot's shading language.
vec3 VERTEX, NORMAL, TANGENT = vec3(1.0, 0.0, 0.0), BINORMAL = vec3(0.0, 0.0, 1.0), VIEW;
vec4 COLOR, CUSTOM0, INSTANCE_CUSTOM, POSITION, FRAGCOORD;
vec2 UV, UV2, SCREEN_UV, POINT_COORD;
mat4 MODEL_MATRIX, MODELVIEW_MATRIX;
int INSTANCE_ID, VERTEX_ID;
bool FRONT_FACING;
vec3 ALBEDO = vec3(1.0), EMISSION = vec3(0.0), LIGHT, LIGHT_COLOR, DIFFUSE_LIGHT = vec3(0.0), SPECULAR_LIGHT = vec3(0.0);
vec3 NORMAL_MAP = vec3(0.5, 0.5, 1.0);
float ALPHA = 1.0, NORMAL_MAP_DEPTH = 1.0, AO = 1.0, ROUGHNESS = 1.0, SPECULAR = 0.5, METALLIC = 0.0, ATTENUATION = 1.0, ALPHA_SCISSOR_THRESHOLD = 0.0;
// Lacquer over the surface, the fluff of cloth, and in how many steps a drawn figure gets its light (0 for the usual light).
float CLEARCOAT = 0.0, CLEARCOAT_ROUGHNESS = 0.05, SHEEN_ROUGHNESS = 0.4, TOON = 0.0;
vec3 SHEEN = vec3(0.0);
vec3 engine_flat_normal;

#ifdef MOVED_LIGHT
vec3 LIGHT_VERTEX;
#endif
#ifdef IN_VERTEX
#define fwidth(x) (x)
#define dFdx(x) (x)
#define dFdy(x) (x)
#endif
#ifdef MOTION
#define FIRST_VARYING 7
#else
#define FIRST_VARYING 5
#endif

