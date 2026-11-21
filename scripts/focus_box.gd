extends StyleBox

# Keyboard focus: a 2px ink outline grown 4px outside the control plus a 2px amber line 5px above the bottom edge,
# so focus differs by shape, not only by colour (A-family SPEC section 3).
const INK := Color("211e1b")
const AMBER := Color("806946")

func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(4)

func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var outer := rect.grow(4)
	for edge: Rect2 in [Rect2(outer.position, Vector2(outer.size.x, 2)), Rect2(outer.position + Vector2(0, outer.size.y - 2), Vector2(outer.size.x, 2)), Rect2(outer.position, Vector2(2, outer.size.y)), Rect2(outer.position + Vector2(outer.size.x - 2, 0), Vector2(2, outer.size.y))]:
		RenderingServer.canvas_item_add_rect(to_canvas_item, edge, INK)
	if rect.size.x > 24 and rect.size.y > 14:
		RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(rect.position + Vector2(10, rect.size.y - 7), Vector2(rect.size.x - 20, 2)), AMBER)
