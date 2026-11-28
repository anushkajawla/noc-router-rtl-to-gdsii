import pya

layout = pya.Layout()
layout.read(input_gds)

top = layout.cell("noc_router")

if top is None:
    raise RuntimeError("Top cell not found")

print("===== GDS STRUCTURE =====")
print("Top cell:", top.name)
print("Cell count:", layout.cells())
print("DBU:", layout.dbu)
print("Bounding box (um):", top.dbbox())

view = pya.LayoutView()
view.load_layout(input_gds, 0)
view.max_hier()
view.zoom_fit()
view.save_image(output_png, 2000, 2000)

print("===== LAYOUT IMAGE SAVED =====")
