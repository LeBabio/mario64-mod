const GeoLayout portail_orange_geo[] = {
	GEO_NODE_START(),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, portail_orange_opaque),
		GEO_DISPLAY_LIST(LAYER_TRANSPARENT, portail_orange_transparent),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
