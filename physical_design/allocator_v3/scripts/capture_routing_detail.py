import pya

view = pya.LayoutView()
view.load_layout(input_gds, 0)
view.max_hier()

view.zoom_box(pya.DBox(100, 100, 120, 120))

view.save_image(output_png, 1800, 1800)

print("ROUTING DETAIL IMAGE SAVED")
