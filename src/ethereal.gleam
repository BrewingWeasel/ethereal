import ethereal/canvas.{type Context}
import ethereal/component
import ethereal/value
import gleam/list
import lustre/effect

pub fn init_animation(id, items) {
  effect.from(fn(_dispatch) {
    let draw_with = fn(canvas, seconds) {
      list.each(items, component.render(
        _,
        value.FrameContext(seconds:, canvas:),
      ))
    }
    start_drawing(id, draw_with)
  })
}

@external(javascript, "./ethereal_ffi.mjs", "startDrawing")
fn start_drawing(id: String, draw_with: fn(Context, Float) -> Nil) -> Nil
