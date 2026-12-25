#[compute]
#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform readonly image2D a;
layout(rgba16f, set = 0, binding = 1) uniform writeonly image2D b;
void main(){ ivec2 q = ivec2(gl_GlobalInvocationID.xy); if(all(lessThan(q, imageSize(a)))) imageStore(b, q, imageLoad(a, q)); }
