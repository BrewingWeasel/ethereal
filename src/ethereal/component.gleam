import ethereal/canvas
import ethereal/value.{type FrameContext}
import gleam/javascript/array
import gleam/option.{type Option, None, Some}
import gleam_community/colour

pub opaque type Component {
  Component(
    create: fn(FrameContext) -> Nil,
    color: Option(value.Value(colour.Colour)),
    rotate: Option(value.Value(Float)),
    anchor_point: value.Value(#(Int, Int)),
    translation: Option(value.Value(#(Int, Int))),
  )
}

fn default() {
  Component(
    create: fn(_ctx) { Nil },
    color: None,
    anchor_point: value.literal(#(0, 0)),
    rotate: None,
    translation: None,
  )
}

fn apply_transformation_when(
  ctx: FrameContext,
  transformation: Option(value.Value(a)),
  default_value: a,
  restore_transform: fn(canvas.Context) -> Nil,
  run_transform: fn(a) -> b,
  draw: fn() -> Nil,
) -> Nil {
  case option.map(transformation, value.resolve(_, ctx)) {
    None -> draw()
    Some(v) if v == default_value -> draw()
    Some(v) -> {
      run_transform(v)
      draw()
      restore_transform(ctx.canvas)
    }
  }
}

pub fn render(elem: Component, ctx: FrameContext) -> Nil {
  case elem.color {
    None -> reset_fill(ctx.canvas)
    Some(color) ->
      color
      |> value.resolve(ctx)
      |> colour.to_css_rgba_string()
      |> set_fill(ctx.canvas, _)
  }

  use <- apply_transformation_when(
    ctx,
    elem.translation,
    #(0, 0),
    restore_ctx,
    fn(point) { set_translation(ctx.canvas, point) },
  )

  use <- apply_transformation_when(
    ctx,
    elem.rotate,
    0.0,
    restore_ctx,
    fn(angle) {
      let anchor_point = value.resolve(elem.anchor_point, ctx)
      set_rotation(ctx.canvas, angle, anchor_point)
    },
  )

  elem.create(ctx)
}

pub fn rectangle(x, y, width, height) -> Component {
  Component(
    ..default(),
    create: fn(ctx: value.FrameContext) {
      render_rectangle(ctx.canvas, x, y, width, height)
    },
    anchor_point: value.literal(#(x + width / 2, y + height / 2)),
  )
}

fn get_polygon_center(points: array.Array(#(Int, Int))) -> #(Int, Int) {
  let #(summed_x, summed_y, count) =
    array.fold(points, #(0, 0, 0), fn(acc, coord) {
      let #(x, y) = coord
      let #(acc_x, acc_y, acc_count) = acc
      #(acc_x + x, acc_y + y, acc_count + 1)
    })
  #(summed_x / count, summed_y / count)
}

pub fn polygon(points) -> Component {
  let points = array.from_list(points)
  Component(
    ..default(),
    create: fn(ctx: value.FrameContext) { render_polygon(ctx.canvas, points) },
    anchor_point: value.literal(get_polygon_center(points)),
  )
}

pub fn polygon_dynamic(points) -> Component {
  let points = array.from_list(points)

  Component(
    ..default(),
    create: fn(ctx) {
      points
      |> array.map(value.resolve(_, ctx))
      |> render_polygon(ctx.canvas, _)
    },
    anchor_point: value.function(fn(seconds) {
      let resolved_points =
        points
        |> array.map(value.resolve(_, seconds))
      get_polygon_center(resolved_points)
    }),
  )
}

pub fn rectangle_dynamic(x, y, width, height) -> Component {
  Component(
    ..default(),
    create: fn(ctx: value.FrameContext) {
      render_rectangle(
        ctx.canvas,
        value.resolve(x, ctx),
        value.resolve(y, ctx),
        value.resolve(width, ctx),
        value.resolve(height, ctx),
      )
    },
    anchor_point: value.function(fn(ctx) {
      #(
        value.resolve(x, ctx) + value.resolve(width, ctx) / 2,
        value.resolve(y, ctx) + value.resolve(height, ctx) / 2,
      )
    }),
  )
}

@external(javascript, "../ethereal_ffi.mjs", "renderRectangle")
fn render_rectangle(
  ctx: canvas.Context,
  x: Int,
  y: Int,
  width: Int,
  height: Int,
) -> Nil

@external(javascript, "../ethereal_ffi.mjs", "renderPolygon")
fn render_polygon(ctx: canvas.Context, points: array.Array(#(Int, Int))) -> Nil

pub fn data(run: fn(FrameContext) -> Nil) -> Component {
  Component(..default(), create: run)
}

pub fn set_color(
  elem: Component,
  color: value.Value(colour.Colour),
) -> Component {
  Component(..elem, color: Some(color))
}

pub fn with_rotation(elem: Component, angle: value.Value(Float)) -> Component {
  Component(..elem, rotate: Some(angle))
}

pub fn with_translation(
  elem: Component,
  by: value.Value(#(Int, Int)),
) -> Component {
  Component(..elem, translation: Some(by))
}

@external(javascript, "../ethereal_ffi.mjs", "setFill")
fn set_fill(ctx: canvas.Context, color: String) -> Nil

@external(javascript, "../ethereal_ffi.mjs", "resetFill")
fn reset_fill(ctx: canvas.Context) -> Nil

@external(javascript, "../ethereal_ffi.mjs", "setRotation")
fn set_rotation(
  ctx: canvas.Context,
  angle: Float,
  anchor_point: #(Int, Int),
) -> Nil

@external(javascript, "../ethereal_ffi.mjs", "setTranslation")
fn set_translation(ctx: canvas.Context, by: #(Int, Int)) -> Nil

@external(javascript, "../ethereal_ffi.mjs", "restoreCtx")
fn restore_ctx(ctx: canvas.Context) -> Nil
