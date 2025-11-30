import gleam/javascript/promise
import html_lustre_converter
import lustre
import lustre/attribute
import lustre/effect
import lustre/element
import lustre/element/html
import lustre/event
import monks/display
import monks/flex_direction
import monks/gap
import monks/height
import monks/margin
import monks_of_style
import plinth/browser/clipboard
import plinth/javascript/global

type Model {
  Model(input: String, output: String, copied: String)
}

type Msg {
  UserTypedInInput(new_input: String)
  UserClickedOutput
  ClipboardSucceededCopy
  ClipboardFailedCopy
  SetTimeoutClearedCopy
}

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)

  let assert Ok(_) = lustre.start(app, "#app", Nil)

  Nil
}

fn init(_arg: Nil) -> #(Model, effect.Effect(Msg)) {
  #(Model("", "", ""), effect.none())
}

fn update(model: Model, msg: Msg) -> #(Model, effect.Effect(Msg)) {
  case msg {
    UserTypedInInput(new_input:) -> #(
      Model(
        ..model,
        input: new_input,
        output: html_lustre_converter.convert(new_input),
      ),
      effect.none(),
    )
    UserClickedOutput -> {
      #(
        model,
        effect.from(fn(dispatch) {
          model.output
          |> clipboard.write_text
          |> promise.tap(fn(result) {
            dispatch(case result {
              Ok(_) -> ClipboardSucceededCopy
              Error(_) -> ClipboardFailedCopy
            })
          })
          Nil
        }),
      )
    }
    ClipboardSucceededCopy -> #(
      Model(..model, copied: "Copied!"),
      effect.from(fn(dispatch) {
        global.set_timeout(3000, fn() { dispatch(SetTimeoutClearedCopy) })
        Nil
      }),
    )
    ClipboardFailedCopy -> #(
      Model(..model, copied: "Unable to copy"),
      effect.from(fn(dispatch) {
        global.set_timeout(3000, fn() { dispatch(SetTimeoutClearedCopy) })
        Nil
      }),
    )
    SetTimeoutClearedCopy -> #(Model(..model, copied: ""), effect.none())
  }
}

fn view(model: Model) -> element.Element(Msg) {
  html.div(
    [
      attribute.styles([
        display.flex,
        flex_direction.column,
        margin.length(monks_of_style.Rem(3.0)),
        gap.length(monks_of_style.Rem(2.0)),
      ]),
    ],
    [
      html.div([attribute.styles([])], [
        html.text("Convert HTML or SVG to lustre syntax. Copy icons from e.g. "),
        html.a([attribute.href("https://iconify.design")], [
          html.text("iconify.design"),
        ]),
        html.text(
          "into the top box and svg will show up in the lower box. Click the lower box to copy and paste into your lustre app.",
        ),
      ]),
      html.textarea(
        [
          attribute.styles([
            height.length(monks_of_style.Rem(8.0)),
          ]),
          attribute.placeholder("Paste svg here"),
          event.on_input(UserTypedInInput),
        ],
        model.input,
      ),
      html.textarea(
        [
          attribute.styles([
            height.length(monks_of_style.Rem(8.0)),
          ]),
          attribute.readonly(True),
          attribute.placeholder("Click here to copy"),
          event.on_click(UserClickedOutput),
        ],
        model.output,
      ),
      html.text(model.copied),
    ],
  )
}
