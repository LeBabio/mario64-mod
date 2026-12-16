const GeoLayout porte_biblio_geo[] = {
	GEO_CULLING_RADIUS(800),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, porte_biblio_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
