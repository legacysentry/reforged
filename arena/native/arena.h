#pragma once
void Arena_Camera( const vec3_t eye, const vec3_t angles );
void Arena_Entity( const cl_entity_t *entity );
void Arena_Ghost( const cl_entity_t *entity );
void Arena_Player( const cl_entity_t *entity, int flinch );
void Arena_Message( const char *name, const byte *data, int size );
void Arena_Fade( int alpha );
void Arena_ViewAnimation( int sequence );
void Arena_SetAngle( void );
