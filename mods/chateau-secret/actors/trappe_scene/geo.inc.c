const GeoLayout trappe_scene_geo[] = {
	GEO_CULLING_RADIUS(600),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, trappe_scene_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
