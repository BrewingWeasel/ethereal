import ethereal
import ethereal/component
import ethereal/value
import ethereal/value/animation
import gleam/dynamic/decode
import gleam/float
import gleam/int
import gleam/list
import gleam/option.{type Option}
import gleam/result
import gleam_community/colour
import javascript/mutable_reference.{type MutableReference}
import lustre
import lustre/attribute
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import lustre/event

pub fn main() {
  let references =
    References(
      mouse_coords: mutable_reference.new(option.None),
      last_timestamp_changed: mutable_reference.new(0.0),
      just_changed_mouse: mutable_reference.new(False),
    )
  let app =
    lustre.application(
      init,
      fn(model, msg) { update(model, msg, references) },
      view,
    )
  let assert Ok(_) = lustre.start(app, "#app", Nil)

  Nil
}

type References {
  References(
    mouse_coords: MutableReference(Option(#(Int, Int))),
    just_changed_mouse: MutableReference(Bool),
    last_timestamp_changed: MutableReference(Float),
  )
}

type Model =
  Nil

fn init(_) -> #(Model, Effect(Msg)) {
  #(Nil, effect.after_paint(fn(dispatch, _) { dispatch(Start) }))
}

type Msg {
  Start
  MouseMoved(Int, Int)
}

fn update(
  model: Model,
  msg: Msg,
  references: References,
) -> #(Model, Effect(Msg)) {
  case msg {
    Start -> #(model, ethereal.init_animation("canvas", draw(references)))
    MouseMoved(x, y) -> {
      mutable_reference.set(references.mouse_coords, option.Some(#(x, y)))
      mutable_reference.set(references.just_changed_mouse, True)
      #(model, effect.none())
    }
  }
}

fn view(_model: Model) -> Element(Msg) {
  html.div(
    [
      attribute.styles([
        #("width", "100%"),
        #("height", "100%"),
        #("background-color", "#231942"),
      ]),
    ],
    [
      html.canvas([
        attribute.id("canvas"),
        // attribute.style("filter", "blur(3px)"),
        attribute.style("opacity", "20%"),
        attribute.width(1000),
        attribute.height(1000),
        event.on("mousemove", {
          use x <- decode.field("offsetX", decode.int)
          use y <- decode.field("offsetY", decode.int)

          decode.success(MouseMoved(x, y))
        }),
      ]),
    ],
  )
}

fn draw(references: References) {
  let triangles =
    list.map(list.range(0, 040), fn(_) {
      let initial_size = int.random(15) + 30
      let duration = 0.8
      let scale_in_out =
        animation.loop(animation.then(
          animation.ease_in_out(animation.transition(
            initial_size,
            initial_size + 15,
            duration,
          )),
          animation.ease_in_out(animation.transition(
            initial_size + 15,
            initial_size,
            duration,
          )),
        ))

      let start_at_x = int.random(1000)
      let start_at_y = int.random(1000)

      // component.rectangle_dynamic(
      //   value.literal(int.random(1000)),
      //   value.literal(int.random(1000)),
      //   scale_in_out,
      //   scale_in_out,
      // )

      let initial_rotation = int.to_float(int.random(360))

      // let movement_transition =
      //   [
      //     #(-1, -1),
      //     #(-1, 0),
      //     #(-1, 1),
      //     #(0, -1),
      //     #(0, 1),
      //     #(1, -1),
      //     #(1, 0),
      //     #(1, 1),
      //   ]
      //   |> list.shuffle()
      //   |> list.drop(int.random(4) + 3)
      //   |> list.prepend(#(0, 0))
      //   |> list.reverse()
      //   |> list.fold(value.literal(#(0, 0)), fn(acc, direction) {
      //     animation.then_transition_to_point(
      //       acc,
      //       #(
      //         direction.0 * { int.random(15) + 15 },
      //         direction.1 * { int.random(15) + 15 },
      //       ),
      //       int.to_float(int.random(4) + 10) /. 10.0,
      //     )
      //   })
      //   |> animation.loop

      let scale_of_movement = 60
      let minimum = 15

      let negative_multiplier = fn() { int.random(3) - 1 }

      let second_point = #(
        negative_multiplier() * { int.random(scale_of_movement) + minimum },
        negative_multiplier() * { int.random(scale_of_movement) + minimum },
      )
      let movement_transition =
        [
          animation.ease_in_out_sin(animation.transition_point(
            #(0, 0),
            second_point,
            int.to_float(int.random(2) + 1),
          )),
          animation.hold(second_point, int.to_float(int.random(3) + 2)),
          animation.ease_in_out_sin(animation.transition_point(
            second_point,
            #(0, 0),
            int.to_float(int.random(2) + 1),
          )),
          animation.hold(#(0, 0), int.to_float(int.random(3) + 2)),
        ]
        |> animation.sequence()
        |> animation.loop()
        |> value.offset_time(int.to_float(int.random(40)) /. 10.0)

      let rgb = case int.random(3) {
        0 -> #(0.368627, 0.329412, 0.556863)
        1 -> #(0.745098, 0.584314, 0.768627)
        _ -> #(0.623529, 0.52549, 0.752941)
      }

      let rotating_transition =
        animation.loop(animation.transition_float(
          initial_rotation,
          initial_rotation +. 360.0,
          int.to_float(int.random(5) + 5),
        ))

      component.polygon_dynamic([
        value.literal(#(start_at_x, start_at_y)),
        value.literal(#(start_at_x, start_at_y + 30)),
        value.literal(#(start_at_x + 30, start_at_y + 30)),
      ])
      // |> component.with_rotation(
      //   value.function(fn(elapsed) {
      //     let distance =
      //       mutable_reference.get(references.mouse_coords)
      //       |> option.map(fn(coords) {
      //         let #(x, y) = coords
      //         let distance =
      //           int.to_float(
      //             int.absolute_value(start_at_x - x)
      //             + int.absolute_value(start_at_y - y),
      //           )
      //         float.max(0.0, 1.0 -. { distance /. 300.0 })
      //       })
      //       |> option.unwrap(0.0)
      //
      //     // let additional =
      //     //   animation.loop(animation.transition_float(
      //     //     0.0,
      //     //     360.0,
      //     //     6.0 *. { 1.0 -. distance },
      //     //   ))
      //
      //     value.resolve(rotating_transition, elapsed) -. distance *. 180.0
      //     // +. value.resolve(
      //     //   additional,
      //     //   elapsed -. mutable_reference.get(references.last_timestamp_changed),
      //     // )
      //   }),
      // )
      |> component.with_translation(movement_transition)
      |> component.set_color(
        value.function(fn(_elapsed) {
          mutable_reference.get(references.mouse_coords)
          |> option.map(fn(coords) {
            let #(x, y) = coords
            let distance =
              int.to_float(
                int.absolute_value(start_at_x - x)
                + int.absolute_value(start_at_y - y),
              )
            float.max(0.0, 1.0 -. distance /. 300.0)
          })
          |> option.unwrap(0.0)
          |> value.interpolate_color(
            colour.from_rgba(rgb.0, rgb.1, rgb.2, 0.2)
              |> result.unwrap(colour.black),
            colour.from_rgba(rgb.0, rgb.1, rgb.2, 0.8)
              |> result.unwrap(colour.black),
            _,
          )
        }),
      )
      // |> component.set_color(animation.transition_color(
      //   colour.blue,
      //   colour.black,
      //   2.0,
      // ))
    })

  // [
  //   component.rectangle(0, 0, 1000, 1000) |> component.set_color("#450920"),
  //   ..triangles
  // ]

  let square_coords =
    list.range(0, 1)
    |> list.map(fn(_) { #(int.random(1000), int.random(1000)) })

  let base_squares =
    list.map(square_coords, fn(info) {
      let #(x, y) = info

      let base_size = int.random(15) + 15

      let size_animation =
        animation.loop(
          animation.sequence([
            animation.ease_in_out_sin(animation.transition(
              base_size,
              base_size + 85,
              1.8,
            )),
            // animation.hold(
            //   base_size + 15,
            //   int.to_float(int.random(24)) /. 10.0 +. 0.8,
            // ),
            animation.ease_in_out_sin(animation.transition(
              base_size + 85,
              base_size,
              1.8,
            )),
            // animation.hold(
          //   base_size,
          //   int.to_float(int.random(24)) /. 10.0 +. 0.8,
          // ),
          ]),
        )
        |> value.offset_time(int.to_float(int.random(40)) /. 10.0)

      component.rectangle_dynamic(
        value.literal(x),
        value.literal(y),
        size_animation,
        size_animation,
      )
      |> component.with_rotation(value.literal(int.to_float(int.random(360))))
    })

  let translate = fn(component, info, by) {
    component
    |> component.with_translation(
      value.function(fn(_elapsed) {
        let #(start_at_x, start_at_y) = info
        let #(x_distance, y_distance, general_multiplier) =
          mutable_reference.get(references.mouse_coords)
          |> option.map(fn(coords) {
            let #(x, y) = coords

            let apply_as_abs = fn(i, f) {
              case i {
                v if v <. 0.0 -> float.negate(f(float.negate(v)))
                v -> f(v)
              }
            }

            let distance =
              int.to_float(
                int.absolute_value(start_at_x - x)
                + int.absolute_value(start_at_y - y),
              )

            #(
              apply_as_abs(int.to_float(start_at_x - x) /. 150.0, fn(v) {
                float.min(v, 1.0)
              }),
              apply_as_abs(int.to_float(start_at_y - y) /. 150.0, fn(v) {
                float.min(v, 1.0)
              }),
              float.max(0.0, 1.0 -. distance /. 300.0),
            )
          })
          |> option.unwrap(#(0.0, 0.0, 0.0))

        #(
          float.round(by *. x_distance *. general_multiplier),
          float.round(by *. y_distance *. general_multiplier),
        )
      }),
    )
  }

  let base_squares =
    list.map2(base_squares, square_coords, fn(component, info) {
      translate(component, info, 45.0)
      |> component.set_color(value.literal(
        colour.from_rgb_hex_string("#5e548e") |> result.unwrap(colour.black),
      ))
    })

  let shifted_squares =
    list.map2(base_squares, square_coords, fn(component, info) {
      translate(component, info, 55.0)
      |> component.set_color(value.literal(
        colour.from_rgb_hex_string("#9f86c0") |> result.unwrap(colour.black),
      ))
    })

  let more_shifted_squares =
    list.map2(base_squares, square_coords, fn(component, info) {
      translate(component, info, 73.0)
      |> component.set_color(value.literal(
        colour.from_rgb_hex_string("#be95c4") |> result.unwrap(colour.black),
      ))
    })

  let triangles =
    list.flatten([more_shifted_squares, shifted_squares, base_squares])

  [
    component.data(fn(ctx) {
      case mutable_reference.get(references.just_changed_mouse) {
        True -> {
          mutable_reference.set(references.just_changed_mouse, False)
          mutable_reference.set(references.last_timestamp_changed, ctx.seconds)
          Nil
        }
        False -> Nil
      }
    }),
    ..triangles
  ]
}
