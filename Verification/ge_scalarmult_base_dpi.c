#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include "svdpi.h"

// Forward declarations of types from ge_scalarmult_base.c
#define crypto_int32 int32_t
#define crypto_uint32 uint32_t
typedef crypto_int32 fe[10];

typedef struct {
    fe X;
    fe Y;
    fe Z;
    fe T;
} ge_p3;

// Forward declarations from ge_scalarmult_base.c
void ge_scalarmult_base(ge_p3 *h, const unsigned char *a);

// Helper function to convert fe to bytes (your existing function)
void fe_to_bytes1(unsigned char *bytes, const fe f)
{
    for (int i = 0; i < 10; i++) {
        uint32_t limb = (uint32_t)f[i];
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
            sv_vec[word_idx] |= ((uint32_t)bytes[byte_idx]) << (byte_pos * 8);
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
void ge_scalarmult_base_dpi(const svBitVecVal* a, // Input scalar (256 bits = 8 words)
                           svBitVecVal* h_X,       // Output X coordinate (320 bits = 10 words)
                           svBitVecVal* h_Y,       // Output Y coordinate (320 bits = 10 words)
                           svBitVecVal* h_Z,       // Output Z coordinate (320 bits = 10 words)
                           svBitVecVal* h_T)       // Output T coordinate (320 bits = 10 words)
{
    unsigned char scalar[32];
    unsigned char coord_bytes[40]; // 320 bits = 40 bytes
    ge_p3 h;

    // Convert SystemVerilog input to C scalar format
    // Assuming 256-bit input = 8 words of 32 bits each
    sv_bitvec_to_bytes(scalar, a, 32);

    // Call the C implementation
    ge_scalarmult_base(&h, scalar);

    // Convert each coordinate from fe format to SystemVerilog format
    // X coordinate
    fe_to_bytes1(coord_bytes, h.X);
    bytes_to_sv_bitvec(h_X, coord_bytes, 40, 10); // 320 bits = 10 words

    // Y coordinate  
    fe_to_bytes1(coord_bytes, h.Y);
    bytes_to_sv_bitvec(h_Y, coord_bytes, 40, 10);

    // Z coordinate
    fe_to_bytes1(coord_bytes, h.Z);
    bytes_to_sv_bitvec(h_Z, coord_bytes, 40, 10);

    // T coordinate
    fe_to_bytes1(coord_bytes, h.T);
    bytes_to_sv_bitvec(h_T, coord_bytes, 40, 10);
}

// Optional: Debug function to print and compare outputs (you can remove this in production)
void debug_print_comparison(const svBitVecVal* a, const ge_p3* h)
{
    unsigned char scalar[32];
    sv_bitvec_to_bytes(scalar, a, 32);
    
    printf("Input scalar: ");
    for (int i = 31; i >= 0; i--) {
        printf("%02x", scalar[i]);
    }
    printf("\n");
    
    printf("C Output:\n");
    unsigned char bytes[40];
    
    fe_to_bytes1(bytes, h->X);
    printf("X: ");
    for (int i = 39; i >= 0; i--) {
        printf("%02x", bytes[i]);
    }
    printf("\n");
    
    fe_to_bytes1(bytes, h->Y);
    printf("Y: ");
    for (int i = 39; i >= 0; i--) {
        printf("%02x", bytes[i]);
    }
    printf("\n");
    
    fe_to_bytes1(bytes, h->Z);
    printf("Z: ");
    for (int i = 39; i >= 0; i--) {
        printf("%02x", bytes[i]);
    }
    printf("\n");
    
    fe_to_bytes1(bytes, h->T);
    printf("T: ");
    for (int i = 39; i >= 0; i--) {
        printf("%02x", bytes[i]);
    }
    printf("\n\n");
}