import ethereal/canvas
import gleam/float
import gleam/int
import gleam/result
import gleam_community/colour

pub type FrameContext {
  FrameContext(seconds: Float, canvas: canvas.Context)
}

pub fn resolve(value: Value(a), context: FrameContext) -> a {
  case value {
    Literal(v) -> v
    Function(f) | Transition(f, _) -> f(context)
  }
}

pub opaque type Value(a) {
  Literal(a)
  Function(fn(FrameContext) -> a)
  Transition(fn(FrameContext) -> a, Float)
}

pub fn literal(a: a) -> Value(a) {
  Literal(a)
}

pub fn function(f: fn(FrameContext) -> a) -> Value(a) {
  Function(f)
}

@internal
pub fn generic_transition(
  from: a,
  to: a,
  duration: Float,
  interpolate: fn(a, a, Float) -> a,
) -> Value(a) {
  Transition(
    fn(context) {
      case context.seconds >=. duration {
        True -> to
        False -> {
          let progress = context.seconds /. duration
          interpolate(from, to, progress)
        }
      }
    },
    duration,
  )
}

@internal
pub fn hold(value, duration) {
  Transition(fn(_) { value }, duration)
}

@internal
pub fn apply_easing(transition, easing_fn) {
  case transition {
    Transition(base, duration) -> {
      Transition(
        fn(context) {
          let progress = context.seconds /. duration
          let eased_progress = easing_fn(progress)
          base(FrameContext(..context, seconds: eased_progress *. duration))
        },
        duration,
      )
    }
    t -> t
  }
}

@internal
pub fn then(transition, second_transition) {
  case transition, second_transition {
    Transition(base, duration), Transition(second, duration2) -> {
      Transition(
        fn(context) {
          case context.seconds >=. duration {
            True ->
              second(
                FrameContext(..context, seconds: context.seconds -. duration),
              )
            False -> base(FrameContext(..context, seconds: context.seconds))
          }
        },
        duration +. duration2,
      )
    }
    _, _ -> second_transition
  }
}

@internal
pub fn then_transition_to(transition, next_point, duration, interpolate) {
  let update_transition = fn(base_duration, get_value_at_base) {
    Transition(
      fn(context) {
        case context.seconds >=. base_duration {
          True -> {
            let seconds_into_this_transition = context.seconds -. base_duration
            case seconds_into_this_transition >=. duration {
              True -> next_point
              False ->
                interpolate(
                  get_value_at_base(
                    FrameContext(..context, seconds: base_duration),
                  ),
                  next_point,
                  seconds_into_this_transition /. duration,
                )
            }
          }
          False -> get_value_at_base(context)
        }
      },
      base_duration +. duration,
    )
  }
  case transition {
    Transition(base, base_duration) -> update_transition(base_duration, base)
    Literal(base) -> update_transition(0.0, fn(_) { base })
    _ -> transition
  }
}

@internal
pub fn loop(transition) {
  case transition {
    Transition(base, duration) -> {
      Function(fn(context) {
        float.modulo(context.seconds, duration)
        |> result.unwrap(context.seconds)
        |> fn(seconds) { FrameContext(..context, seconds:) }
        |> base()
      })
    }
    t -> t
  }
}

pub fn offset_time(transition, time) {
  case transition {
    Transition(base, duration) -> {
      Transition(
        fn(context) {
          base(FrameContext(..context, seconds: context.seconds -. time))
        },
        duration,
      )
    }
    Function(base) -> {
      Function(fn(context) {
        base(FrameContext(..context, seconds: context.seconds -. time))
      })
    }
    Literal(t) -> Literal(t)
  }
}

pub fn interpolate_float(from: Float, to: Float, progress: Float) -> Float {
  from +. { to -. from } *. progress
}

pub fn interpolate_int(from: Int, to: Int, progress: Float) -> Int {
  from + float.round(int.to_float({ to - from }) *. progress)
}

pub fn interpolate_point(
  from: #(Int, Int),
  to: #(Int, Int),
  progress: Float,
) -> #(Int, Int) {
  let #(from_x, from_y) = from
  let #(to_x, to_y) = to
  #(
    interpolate_int(from_x, to_x, progress),
    interpolate_int(from_y, to_y, progress),
  )
}

pub fn interpolate_color(
  from: colour.Colour,
  to: colour.Colour,
  progress: Float,
) -> colour.Colour {
  let #(from_r, from_g, from_b, from_a) = colour.to_rgba(from)
  let #(to_r, to_g, to_b, to_a) = colour.to_rgba(to)
  colour.from_rgba(
    interpolate_float(from_r, to_r, progress),
    interpolate_float(from_g, to_g, progress),
    interpolate_float(from_b, to_b, progress),
    interpolate_float(from_a, to_a, progress),
  )
  |> result.unwrap(from)
}
