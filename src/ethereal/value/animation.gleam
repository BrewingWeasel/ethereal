import gleam_community/colour
import ethereal/value
import gleam/list
import gleam/result
import gleam_community/maths

pub fn transition(from: Int, to: Int, duration: Float) -> value.Value(Int) {
  value.generic_transition(from, to, duration, value.interpolate_int)
}

pub fn transition_float(
  from: Float,
  to: Float,
  duration: Float,
) -> value.Value(Float) {
  value.generic_transition(from, to, duration, value.interpolate_float)
}

pub fn transition_point(
  from: #(Int, Int),
  to: #(Int, Int),
  duration: Float,
) -> value.Value(#(Int, Int)) {
  value.generic_transition(from, to, duration, value.interpolate_point)
}

pub fn transition_color(from: colour.Colour, to: colour.Colour, duration: Float) -> value.Value(colour.Colour) {
  value.generic_transition(from, to, duration, value.interpolate_color)
}

pub fn then_transition_to_point(
  from: value.Value(#(Int, Int)),
  to: #(Int, Int),
  duration: Float,
) -> value.Value(#(Int, Int)) {
  value.then_transition_to(from, to, duration, value.interpolate_point)
}

pub fn sequence(values: List(value.Value(a))) -> value.Value(a) {
  values
  |> list.reduce(value.then)
  |> result.lazy_unwrap(fn() {
    case values {
      [first] -> first
      _ -> panic as "Cannot create sequence from empty list"
    }
  })
}

pub const hold = value.hold

pub const loop = value.loop

pub const then = value.then

pub fn ease_in_out(transition) {
  let easing = fn(t) {
    case t <. 0.5 {
      True -> 2.0 *. t *. t
      False -> -1.0 +. { 4.0 -. 2.0 *. t } *. t
    }
  }
  value.apply_easing(transition, easing)
}

pub fn ease_in_out_sin(transition) {
  let easing = fn(t) { { 1.0 -. maths.cos(t *. maths.pi()) } /. 2.0 }
  value.apply_easing(transition, easing)
}

pub fn ease_in(transition) {
  let easing = fn(t) { 1.0 -. maths.cos({ t *. maths.pi() } /. 2.0) }
  value.apply_easing(transition, easing)
}

pub fn ease_out(transition) {
  let easing = fn(t) { maths.sin({ t *. maths.pi() } /. 2.0) }
  value.apply_easing(transition, easing)
}
