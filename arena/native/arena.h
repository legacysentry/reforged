#pragma once
void Arena_Camera( const vec3_t eye, const vec3_t angles );
void Arena_Entity( const cl_entity_t *entity );
void Arena_Player( const cl_entity_t *entity );
void Arena_Message( const char *name, const byte *data, int size );
void Arena_Fade( int alpha );
