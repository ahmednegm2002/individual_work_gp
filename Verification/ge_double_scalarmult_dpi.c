#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include "svdpi.h"

// Forward declarations of types from ge_double_scalarmult.c
#define crypto_int32 int32_t
#define crypto_uint32 uint32_t
typedef crypto_int32 fe[10];

typedef struct {
    fe X;
    fe Y;
    fe Z;
    fe T;
} ge_p3;

typedef struct {
    fe X;
    fe Y;
    fe Z;
} ge_p2;

// Forward declarations from ge_double_scalarmult.c
void ge_double_scalarmult_vartime(ge_p2 *r, const unsigned char *a, const ge_p3 *A, const unsigned char *b);

// Helper function to convert fe to bytes
void fe_to_bytes1(unsigned char *bytes, const fe f)
{
    for (int i = 0; i < 10; i++) {
        crypto_uint32 limb = (crypto_uint32)f[i];
        bytes[4*i + 0] = limb & 0xff;
        bytes[4*i + 1] = (limb >> 8) & 0xff;
        bytes[4*i + 2] = (limb >> 16) & 0xff;
        bytes[4*i + 3] = (limb >> 24) & 0xff;
    }
}

// Helper function to convert bytes to SystemVerilog bit vector format
void bytes_to_sv_bitvec(svBitVecVal* sv_vec, const unsigned char* bytes, int num_bytes, int sv_width_words)
{
    // Clear the output vector first
    for (int i = 0; i < sv_width_words; i++) {
        sv_vec[i] = 0;
    }
    
    // Convert bytes to SystemVerilog format
    // SystemVerilog uses little-endian 32-bit words, but bytes within each word are also little-endian
    for (int byte_idx = 0; byte_idx < num_bytes; byte_idx++) {
        int word_idx = byte_idx / 4;
        int byte_pos = byte_idx % 4;
        
        if (word_idx < sv_width_words) {
            sv_vec[word_idx] |= ((crypto_uint32)bytes[byte_idx]) << (byte_pos * 8);
        }
    }
}

// Helper function to convert SystemVerilog bit vector to bytes
void sv_bitvec_to_bytes(unsigned char* bytes, const svBitVecVal* sv_vec, int num_bytes)
{
    for (int byte_idx = 0; byte_idx < num_bytes; byte_idx++) {
        int word_idx = byte_idx / 4;
        int byte_pos = byte_idx % 4;
        bytes[byte_idx] = (sv_vec[word_idx] >> (byte_pos * 8)) & 0xFF;
    }
}

// DPI-C wrapper function
void ge_double_scalarmult_dpi(
    const svBitVecVal* a,     // First input scalar (256 bits = 8 words)
    const svBitVecVal* b,     // Second input scalar (256 bits = 8 words)
    const svBitVecVal* A_X,   // Input point A.X coordinate (320 bits = 10 words)
    const svBitVecVal* A_Y,   // Input point A.Y coordinate (320 bits = 10 words)
    const svBitVecVal* A_Z,   // Input point A.Z coordinate (320 bits = 10 words)
    const svBitVecVal* A_T,   // Input point A.T coordinate (320 bits = 10 words)
    svBitVecVal* r_X,         // Output point r.X coordinate (320 bits = 10 words)
    svBitVecVal* r_Y,         // Output point r.Y coordinate (320 bits = 10 words)
    svBitVecVal* r_Z          // Output point r.Z coordinate (320 bits = 10 words)
)
{
    unsigned char scalar_a[32], scalar_b[32];
    unsigned char coord_bytes[40]; // 320 bits = 40 bytes
    ge_p3 A;
    ge_p2 r;

    // Convert SystemVerilog input scalars to C format
    sv_bitvec_to_bytes(scalar_a, a, 32);
    sv_bitvec_to_bytes(scalar_b, b, 32);

    // Convert input point A coordinates from SystemVerilog to fe format
    // X coordinate
    sv_bitvec_to_bytes(coord_bytes, A_X, 40);
    for(int i = 0; i < 10; i++) {
        A.X[i] = ((crypto_int32*)coord_bytes)[i];
    }

    // Y coordinate
    sv_bitvec_to_bytes(coord_bytes, A_Y, 40);
    for(int i = 0; i < 10; i++) {
        A.Y[i] = ((crypto_int32*)coord_bytes)[i];
    }

    // Z coordinate
    sv_bitvec_to_bytes(coord_bytes, A_Z, 40);
    for(int i = 0; i < 10; i++) {
        A.Z[i] = ((crypto_int32*)coord_bytes)[i];
    }

    // T coordinate
    sv_bitvec_to_bytes(coord_bytes, A_T, 40);
    for(int i = 0; i < 10; i++) {
        A.T[i] = ((crypto_int32*)coord_bytes)[i];
    }

    // Call the C implementation
    ge_double_scalarmult_vartime(&r, scalar_a, &A, scalar_b);

    // Convert result coordinates from fe format to SystemVerilog format
    // X coordinate
    fe_to_bytes1(coord_bytes, r.X);
    bytes_to_sv_bitvec(r_X, coord_bytes, 40, 10); // 320 bits = 10 words

    // Y coordinate
    fe_to_bytes1(coord_bytes, r.Y);
    bytes_to_sv_bitvec(r_Y, coord_bytes, 40, 10);

    // Z coordinate
    fe_to_bytes1(coord_bytes, r.Z);
    bytes_to_sv_bitvec(r_Z, coord_bytes, 40, 10);
}

// Optional: Debug function to print and compare outputs
void debug_print_comparison(const svBitVecVal* a, const svBitVecVal* b, const ge_p3* A, const ge_p2* r)
{
    unsigned char scalar_a[32], scalar_b[32];
    sv_bitvec_to_bytes(scalar_a, a, 32);
    sv_bitvec_to_bytes(scalar_b, b, 32);
    
    printf("Input scalar a: ");
    for (int i = 31; i >= 0; i--) {
        printf("%02x", scalar_a[i]);
    }
    printf("\n");

    printf("Input scalar b: ");
    for (int i = 31; i >= 0; i--) {
        printf("%02x", scalar_b[i]);
    }
    printf("\n");
    
    printf("Input point A:\n");
    unsigned char bytes[40];
    
    fe_to_bytes1(bytes, A->X);
    printf("X: ");
    for (int i = 39; i >= 0; i--) {
        printf("%02x", bytes[i]);
    }
    printf("\n");
    
    fe_to_bytes1(bytes, A->Y);
    printf("Y: ");
    for (int i = 39; i >= 0; i--) {
        printf("%02x", bytes[i]);
    }
    printf("\n");
    
    fe_to_bytes1(bytes, A->Z);
    printf("Z: ");
    for (int i = 39; i >= 0; i--) {
        printf("%02x", bytes[i]);
    }
    printf("\n");
    
    fe_to_bytes1(bytes, A->T);
    printf("T: ");
    for (int i = 39; i >= 0; i--) {
        printf("%02x", bytes[i]);
    }
    printf("\n");

    printf("Output point r:\n");
    fe_to_bytes1(bytes, r->X);
    printf("X: ");
    for (int i = 39; i >= 0; i--) {
        printf("%02x", bytes[i]);
    }
    printf("\n");
    
    fe_to_bytes1(bytes, r->Y);
    printf("Y: ");
    for (int i = 39; i >= 0; i--) {
        printf("%02x", bytes[i]);
    }
    printf("\n");
    
    fe_to_bytes1(bytes, r->Z);
    printf("Z: ");
    for (int i = 39; i >= 0; i--) {
        printf("%02x", bytes[i]);
    }
    printf("\n\n");
} 