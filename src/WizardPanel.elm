module WizardPanel exposing (view)

{-| The Vega wizard as a **source pane** for the `Editor` shell (a `Panel`): a structured, form-based
alternative to the code editor for the same file. The shell shows it next to the "Code" view in the
code pane's title bar; switching between them is the shell's job.

The contract is `Int -> String -> Html String`: given the active tab (unused — one tab) and the file's
current source, render a form (parsed from that source with `Wizard.parse`) whose every change emits
the **regenerated full source** (`Wizard.generate`). The shell folds that back into the file — so the
form and the code stay two views of one program.

The basic chart controls are always visible; the chart frame and mark options live in a folded
"Advanced" `<details>` section at the bottom (its open/closed state lives in the DOM, so this stateless
panel needs no extra state). Controls emit on **change** (blur), so typing in a text field doesn't
regenerate — and reset the caret — on every keystroke.
-}

import Field exposing (Field)
import Html exposing (Html, div, input, label, node, option, select, text, textarea)
import Html.Attributes exposing (checked, class, placeholder, rows, selected, type_, value)
import Html.Events exposing (on)
import Json.Decode as Decode
import Wizard exposing (Form)


view : Int -> String -> Html String
view _ source =
    let
        form =
            Wizard.parse source

        cols =
            Wizard.headers form.csv
    in
    div [ class "wiz-panel" ]
        [ field "Chart type"
            (picker Wizard.markChoices #mark form)
        , field "Data (CSV)"
            (textarea
                [ class "wiz-input wiz-csv", rows 8, value form.csv, onEditField #csv form ]
                []
            )
        , field "X axis"
            (twin
                (picker cols #xField form)
                (picker Wizard.typeChoices #xType form)
            )
        , field "Y axis"
            (twin
                (picker cols #yField form)
                (picker Wizard.typeChoices #yType form)
            )
        , field "Colour by"
            (picker ("" :: cols) #color form)
        , advanced form
        ]


{-| The folded "Advanced" section: chart title, size and mark options. -}
advanced : Form -> Html String
advanced form =
    node "details"
        [ class "wiz-advanced" ]
        [ node "summary" [ class "wiz-summary" ] [ text "Advanced" ]
        , field "Title"
            (textField "Chart title" #title form)
        , field "Size (width × height)"
            (twin
                (textField "width" #width form)
                (textField "height" #height form)
            )
        , field "Mark options"
            (twin
                (checkboxField "Tooltip" #tooltip form)
                (checkboxField "Point markers" #point form)
            )
        , field "Opacity (0–1)"
            (textField "1" #opacity form)
        , field "Interpolate (line/area)"
            (picker Wizard.interpolateChoices #interpolate form)
        , field "Inner radius (donut)"
            (textField "0" #innerRadius form)
        ]


field : String -> Html String -> Html String
field labelText control =
    div [ class "wiz-field" ]
        [ div [ class "wiz-field-label" ] [ text labelText ]
        , control
        ]


twin : Html String -> Html String -> Html String
twin a b =
    div [ class "wiz-twin" ] [ a, b ]


{-| A `<select>` whose choice updates `f` on `form` and emits the regenerated source. -}
picker : List String -> Field Form String -> Form -> Html String
picker choices f form =
    let
        current =
            f.get form
    in
    select [ class "wiz-input", onEditField f form ]
        (List.map
            (\c ->
                option [ value c, selected (c == current) ]
                    [ text
                        (if c == "" then
                            "(none)"

                         else
                            c
                        )
                    ]
            )
            choices
        )


textField : String -> Field Form String -> Form -> Html String
textField hint f form =
    input [ class "wiz-input", placeholder hint, value (f.get form), onEditField f form ] []


checkboxField : String -> Field Form Bool -> Form -> Html String
checkboxField labelText f form =
    label [ class "wiz-check" ]
        [ input [ type_ "checkbox", checked (f.get form), onCheckField f form ] []
        , text (" " ++ labelText)
        ]


{-| Emit the regenerated source from a control's new string value, on change (blur). -}
onEditField : Field Form String -> Form -> Html.Attribute String
onEditField f form =
    on "change"
        (Decode.map (\v -> Wizard.generate (f.set v form))
            (Decode.at [ "target", "value" ] Decode.string)
        )


onCheckField : Field Form Bool -> Form -> Html.Attribute String
onCheckField f form =
    on "change"
        (Decode.map (\b -> Wizard.generate (f.set b form))
            (Decode.at [ "target", "checked" ] Decode.bool)
        )
