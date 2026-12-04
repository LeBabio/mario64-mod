const GeoLayout portail_bleu_geo[] = {
	GEO_NODE_START(),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, portail_bleu_opaque),
		GEO_DISPLAY_LIST(LAYER_TRANSPARENT, portail_bleu_transparent),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
