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

import Form.Editor as FE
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
        [ FE.view (basicEditor cols) Wizard.generate form
        , node "details"
            [ class "wiz-advanced" ]
            [ node "summary" [ class "wiz-summary" ] [ text "Advanced" ]
            , FE.view advancedEditor Wizard.generate form
            ]
        ]


basicEditor : List String -> FE.EditorOf Form
basicEditor cols =
    (derive FE.EditorOf Form)
        |> FE.toBuilder
        |> FE.label #mark "Chart type"
        |> FE.withWidget #mark (wizSelect Wizard.markChoices)
        |> FE.label #csv "Data (CSV)"
        |> FE.withWidget #csv wizTextarea
        |> FE.label #xField "X axis field"
        |> FE.withWidget #xField (wizSelect cols)
        |> FE.label #xType "X axis type"
        |> FE.withWidget #xType (wizSelect Wizard.typeChoices)
        |> FE.label #yField "Y axis field"
        |> FE.withWidget #yField (wizSelect cols)
        |> FE.label #yType "Y axis type"
        |> FE.withWidget #yType (wizSelect Wizard.typeChoices)
        |> FE.label #color "Colour by"
        |> FE.withWidget #color (wizSelect ("" :: cols))
        |> FE.hide #title
        |> FE.hide #width
        |> FE.hide #height
        |> FE.hide #tooltip
        |> FE.hide #point
        |> FE.hide #opacity
        |> FE.hide #interpolate
        |> FE.hide #innerRadius
        |> FE.build


advancedEditor : FE.EditorOf Form
advancedEditor =
    (derive FE.EditorOf Form)
        |> FE.toBuilder
        |> FE.hide #mark
        |> FE.hide #csv
        |> FE.hide #xField
        |> FE.hide #xType
        |> FE.hide #yField
        |> FE.hide #yType
        |> FE.hide #color
        |> FE.label #title "Title"
        |> FE.placeholder #title "Chart title"
        |> FE.withWidget #title wizText
        |> FE.label #width "Width"
        |> FE.placeholder #width "width"
        |> FE.withWidget #width wizText
        |> FE.label #height "Height"
        |> FE.placeholder #height "height"
        |> FE.withWidget #height wizText
        |> FE.label #tooltip "Tooltip"
        |> FE.withWidget #tooltip wizCheck
        |> FE.label #point "Point markers"
        |> FE.withWidget #point wizCheck
        |> FE.label #opacity "Opacity (0–1)"
        |> FE.placeholder #opacity "1"
        |> FE.withWidget #opacity wizText
        |> FE.label #interpolate "Interpolate (line/area)"
        |> FE.withWidget #interpolate (wizSelect Wizard.interpolateChoices)
        |> FE.label #innerRadius "Inner radius (donut)"
        |> FE.placeholder #innerRadius "0"
        |> FE.withWidget #innerRadius wizText
        |> FE.build


field : String -> Html msg -> Html msg
field labelText control =
    div [ class "wiz-field" ]
        [ div [ class "wiz-field-label" ] [ text labelText ]
        , control
        ]


wizSelect : List String -> FE.Widget String
wizSelect choices =
    FE.customWidget
        (\lbl _ current onChange ->
            field lbl
                (select [ class "wiz-input", onChangeValue onChange ]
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
                )
        )


wizTextarea : FE.Widget String
wizTextarea =
    FE.customWidget
        (\lbl _ val onChange ->
            field lbl
                (textarea [ class "wiz-input wiz-csv", rows 8, value val, onChangeValue onChange ] [])
        )


wizText : FE.Widget String
wizText =
    FE.customWidget
        (\lbl hint val onChange ->
            field lbl
                (input [ class "wiz-input", placeholder hint, value val, onChangeValue onChange ] [])
        )


wizCheck : FE.Widget Bool
wizCheck =
    FE.customWidget
        (\lbl _ val onChange ->
            div [ class "wiz-field" ]
                [ label [ class "wiz-check" ]
                    [ input [ type_ "checkbox", checked val, onChangeChecked onChange ] []
                    , text (" " ++ lbl)
                    ]
                ]
        )


onChangeValue : (String -> msg) -> Html.Attribute msg
onChangeValue toMsg =
    on "change" (Decode.map toMsg (Decode.at [ "target", "value" ] Decode.string))


onChangeChecked : (Bool -> msg) -> Html.Attribute msg
onChangeChecked toMsg =
    on "change" (Decode.map toMsg (Decode.at [ "target", "checked" ] Decode.bool))
