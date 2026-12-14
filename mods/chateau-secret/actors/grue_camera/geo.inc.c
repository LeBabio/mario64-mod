const GeoLayout grue_camera_geo[] = {
	GEO_CULLING_RADIUS(1600),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, grue_camera_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
