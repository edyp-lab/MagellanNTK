#' @title Shiny module `nav_single_process()`
#'
#' @description The module navigation can be launched via a Shiny app.
#' This is the core module of MagellanNTK
#'
#' @param id A `character(1)` which defines the id of the module. It is the same
#' as for the ui() function.
#'
#' @param dataIn An instance of the `SummarizedExperiment` class
#' @param is.skipped A `boolean` which indicates whether the pipeline or process
#' is skipped (TRUE) or not (FALSE)
#' @param is.enabled A `boolean`. This variable is used as a remote command to
#' specify if the corresponding module is enabled/disabled in the calling module
#' of upper level.
#' For example, if this module is disabled, then this variable is set to TRUE.
#' Then, all the widgets will be disabled. If not, the enabling/disabling of
#' widgets is deciding by this module.
#'
#' @param remoteResetUI An `integer` which acts as a remote command to reset the
#' UI part of the module Its value is incremented on a external event and it is
#' used to trigger an event in the module
#' @param status A boolean which indicates whether the current status of the
#' process
#' @param verbose A `boolean` to indicate whether to turn off (FALSE) or ON
#' (TRUE) the verbose mode for logs.
#' @param usermod A `character()` to specifies the running mode of MagellanNTK:
#' 'user' (default) or 'dev'. 
#' @param sendDataIfReset A `boolean` to indicate if the reseted value must
#' be send to the caller in case of reseting the process. This is usefule for
#' example for the Convert process
#'
#' @return A shiny App
#'
#' @examples
#' if (interactive()) {
#'   nav_single_process()
#' }
#'
#' @name nav_single_process
#'
#' @author Samuel Wieczorek
#'
#' @importFrom shinyjs useShinyjs hidden toggle toggleState info hide show disabled inlineCSS extendShinyjs
#'
NULL

#' @param id A `character(1)` which defines the id of the module.
#' It is the same as for the server() function.
#'
#' @rdname nav_single_process
#'
#' @export
#'
nav_single_process_ui <- function(id) {
  ns <- NS(id)

  tagList(
    div(
      uiOutput(ns("background_ui")),
      uiOutput(ns("process_panel_ui_process"))
    ),
    shiny::absolutePanel(
      left = 50,
      top = 20,
      actionButton(ns("btn_eda_singleProcess"),
        label = "EDA",
        style = "padding: 0px; margin: 0px; border: none;
          background-size: cover; background-position: center;
          background-color: transparent;
          font-size: 12px; z-index: 999999999999;"
      )
    )
  )
}

#' @rdname nav_single_process
#'
#' @importFrom stats setNames
#' @import shiny
#'
#' @export
#'
nav_single_process_server <- function(
  # nocov start
  id = NULL,
  dataIn = reactive({
    NULL
  }),
  status = reactive({
    NULL
  }),
  remoteResetUI = reactive({
    0
  }),
  is.enabled = TRUE,
  is.skipped = FALSE,
  verbose = FALSE,
  usermod = "user",
  sendDataIfReset = TRUE
  # nocov end
) {
  ### -------------------------------------------------------------###
  ###                                                             ###
  ### ------------------- MODULE SERVER --------------------------###
  ###                                                             ###
  ### -------------------------------------------------------------###
  moduleServer(id, function(input, output, session) {
    ns <- session$ns

    # Reactive values that will be used to output the current dataset when
    # the last step is validated
    dataOut <- reactiveValues(
      trigger = NULL,
      value = NULL
    )

    rv <- reactiveValues(
      # Contains the return value of the process module that has been called
      proc = NULL,

      # steps.status A boolean vector which contains the status
      # (validated, skipped or undone) of the steps
      steps.status = NULL,

      # dataIn Contains the dataset passed by argument to the
      # module server
      dataIn = NULL,

      # temp.dataIn This variable is used to serves as a tampon
      # between the input of the module and the functions.
      temp.dataIn = NULL,


      # A vector of boolean where each element indicates whether
      # the corresponding process is skipped or not
      # ONLY USED WITH PIPELINE
      steps.skipped = NULL,
      prev.remoteResetUI = 1,

      # current.pos Stores the current cursor position in the
      # timeline and indicates which of the process' steps is active
      current.pos = 1,
      length = NULL,
      config = NULL,
      rstBtn = reactive({
        0
      }),
      doProceedAction = NULL,
      history = InitializeHistory(),
      btnEvents = 0
    )
    # nocov start
    observeEvent(input$btn_eda_singleProcess, {
      req(session$userData$funcs)
      req(rv$dataset2EDA)

      parts_infos_dataset <- strsplit(session$userData$funcs$infos_dataset,
        "::",
        fixed = TRUE
      )[[1]]
      do.call(
        getExportedValue(parts_infos_dataset[1], paste0(
          parts_infos_dataset[2],
          "_server"
        )),
        list(
          id = "eda1",
          dataIn = reactive({
            rv$dataset2EDA
          })
        )
      )

      parts_history_dataset <- strsplit(session$userData$funcs$history_dataset,
        "::",
        fixed = TRUE
      )[[1]]
      do.call(
        getExportedValue(
          parts_history_dataset[1],
          paste0(parts_history_dataset[2], "_server")
        ),
        list(
          id = "eda2",
          dataIn = reactive({
            rv$dataset2EDA
          })
        )
      )

      parts_view_dataset <- strsplit(session$userData$funcs$view_dataset, "::",
        fixed = TRUE
      )[[1]]
      do.call(
        getExportedValue(parts_view_dataset[1], paste0(
          parts_view_dataset[2],
          "_server"
        )),
        list(
          id = "eda3",
          dataIn = reactive({
            rv$dataset2EDA
          })
        )
      )

      shiny::showModal(
        shiny::modalDialog(
          shiny::tabsetPanel(
            id = ns("tabcard"),
            shiny::tabPanel(
              title = h3("Infos", style = "margin-right: 30px;"),
              do.call(
                getExportedValue(
                  parts_infos_dataset[1],
                  paste0(parts_infos_dataset[2], "_ui")
                ),
                list(id = ns("eda1"))
              )
            ),
            shiny::tabPanel(
              style = "overflow-y: auto; height: 80vh;",
              title = h3("History", style = "margin-right: 30px;"),
              do.call(
                getExportedValue(
                  parts_history_dataset[1],
                  paste0(parts_history_dataset[2], "_ui")
                ),
                list(id = ns("eda2"))
              )
            ),
            shiny::tabPanel(
              title = h3("EDA"),
              do.call(
                getExportedValue(
                  parts_view_dataset[1],
                  paste0(parts_view_dataset[2], "_ui")
                ),
                list(id = ns("eda3"))
              )
            )
          ),
          size = "l"
        )
      )
    })
    # nocov end
    output$background_ui <- renderUI({
      div(class = "background_sidebar",
          style = paste0(
        "background-color: ", MagellanNTK::default_theme(session$userData$usermod)$bgcolor_pipeline_sidebar, "; 
      border-right: ", default_layout$line_width, "px solid ", default_layout$line_color, "; 
      margin-left: -100px; width: 354px; height:100%; position:fixed; z-index:-1;"))
    })
    
    output$process_panel_ui_process <- renderUI({
      shiny::absolutePanel(
        left = default_layout$left_pipeline_sidebar,
        top = 0,
        height = default_layout$height_pipeline_sidebar,
        width = "350px",
        # sidebar style, containing info for the process
        # (timeline, buttons, parameters)
        class = "process_panel",
        style = paste0(
          "position : absolute; ",
          "background-color: ",
          MagellanNTK::default_theme(
            session$userData$usermod
          )$bgcolor_pipeline_sidebar, "; ",
          "border-right: ", default_layout$line_width, "px solid ",
          default_layout$line_color, ";",
          "height: 100vh;"
        ),
        div(
          style = " align-items: center;
          justify-content: center;",
          uiOutput(ns("proc_datasetNameUI")),
        ),
        div(
          id = ns("div_process_panel_ui_process_ui"),
          uiOutput(ns("process_btns_ui")),
          uiOutput(ns("testTL")),
          uiOutput(ns("EncapsulateScreens_process_ui"))
        )
      )
    })

    output$process_btns_ui <- renderUI({
      div(
        class = "process_btns",
        style = paste0(
          "
        display: flex; ",
          "padding-top: ", default_layout$padding_top_nav_process_ui, "px;",
          "padding-left: ", default_layout$padding_left_nav_process_ui, "px;",
          "align-items: center; ",
          "justify-content: center;",
          "background-color: ", MagellanNTK::default_theme(
            session$userData$usermod
          )$bgcolor_process_timeline, ";",
          "border-top: ", default_layout$line_width, "px solid ",
          default_layout$line_color, ";"
        ),
        uiOutput(ns("prevBtnUI")),
        mod_modalDialog_ui(id = ns("rstBtn")),
        div(id = ns("process_DoBtn"), uiOutput(ns("DoBtn"))),
        div(id = ns("process_DoProceedBtn"), uiOutput(ns("DoProceedBtn"))),
        uiOutput(ns("nextBtnUI"))
      )
    })

    output$prevBtnUI <- renderUI({
      req(rv$config)
      rv$current.pos

      widget <- actionButton(ns("prevBtn"),
        tl_h_prev_icon,
        style = btn_css_style
      )

      if (length(rv$config@steps) == 1) {
        .cond <- FALSE
      } else {
        .cond <- rv$current.pos != 1
      }

      MagellanNTK::toggleWidget(widget, .cond)
    })

    output$nextBtnUI <- renderUI({
      req(rv$config)
      rv$current.pos

      widget <- actionButton(ns("nextBtn"),
        tl_h_next_icon,
        style = btn_css_style
      )

      if (length(rv$config@steps) == 1) {
        .cond <- FALSE
      } else {
        .cond <- rv$current.pos < length(rv$config@steps)
      }

      MagellanNTK::toggleWidget(widget, .cond)
    })

    output$DoBtn <- renderUI({
      rv$current.pos
      rv$steps.status

      enable.do.Btns <- FALSE
      len <- length(rv$config@steps)


      enable.do.Btns <- unname(
        rv$steps.status[rv$current.pos]
      ) != stepStatus$VALIDATED &&
        unname(rv$steps.status[len]) != stepStatus$VALIDATED &&
        (!is.null(dataIn())) &&
        unname(rv$steps.status[rv$current.pos]) != stepStatus$SKIPPED &&
        unname(rv$steps.status[len]) != stepStatus$SKIPPED &&
        (!is.null(dataIn())) &&
        status() != stepStatus$SKIPPED && rv$steps.enabled[rv$current.pos]

      if (unlist(strsplit(id, "_"))[2] == "Convert") {
        enable.do.Btns <- TRUE
      }

      if (unname(rv$steps.status["Description"]) != stepStatus$VALIDATED) {
        if (rv$current.pos > 1) {
          enable.do.Btns <- FALSE
        } else if (rv$current.pos == 1) {
          enable.do.Btns <- TRUE
        }
      } else {
        if (rv$current.pos > 1) {
          enable.do.Btns <- TRUE
        } else if (rv$current.pos == 1) {
          enable.do.Btns <- FALSE
        }
      }

      widget <- actionButton(ns("DoBtn"), "Run", style = btn_css_style)
      MagellanNTK::toggleWidget(widget, enable.do.Btns)
    })


    output$DoProceedBtn <- renderUI({
      dataIn()
      rv$current.pos
      rv$steps.status

      widget <- actionButton(ns("DoProceedBtn"),
        tagList("Run ", shiny::icon("arrow-right")),
        style = btn_css_style
      )


      enable.doProceed.Btns <- FALSE
      len <- length(rv$config@steps)

      enable.doProceed.Btns <- unname(
        rv$steps.status[rv$current.pos]
      ) != stepStatus$VALIDATED &&
        unname(rv$steps.status[len]) != stepStatus$VALIDATED &&
        (!is.null(dataIn())) &&
        unname(rv$steps.status[rv$current.pos]) != stepStatus$SKIPPED &&
        unname(rv$steps.status[len]) != stepStatus$SKIPPED &&
        (!is.null(dataIn())) &&
        status() != stepStatus$SKIPPED && rv$steps.enabled[rv$current.pos]

      if (len > 1) {
        enable.doProceed.Btns <- enable.doProceed.Btns && rv$current.pos != len
      }

      if (unlist(strsplit(id, "_"))[2] == "Convert") {
        enable.doProceed.Btns <- TRUE
      }

      if (unname(rv$steps.status["Description"]) != stepStatus$VALIDATED) {
        if (rv$current.pos > 1) {
          enable.doProceed.Btns <- FALSE
        } else if (rv$current.pos == 1) {
          enable.doProceed.Btns <- TRUE
        }
      } else {
        if (rv$current.pos > 1) {
          enable.doProceed.Btns <- TRUE
        } else if (rv$current.pos == 1) {
          enable.doProceed.Btns <- FALSE
        }
      }

      MagellanNTK::toggleWidget(widget, enable.doProceed.Btns)
    })

    output$proc_datasetNameUI <- renderUI({
      div(
        style = "padding-left: 90px; font-size:20px;",
        id
      )
    })
    # nocov start
    observeEvent(status(), {
      rv$status <- status()
    })

    # Catch any event on the 'id' parameter. As this parameter is static
    # and is attached to the server, this function can be view as the
    # initialization of the server module. This code is generic to both
    # process and pipeline modules
    # observeEvent(c(id, dataIn()), ignoreInit = FALSE, ignoreNULL = TRUE, {
    observeEvent(id,
      ignoreInit = FALSE,
      ignoreNULL = TRUE,
      {
        rv$rstBtn()
        rv$btnEvents
        rv$prev.remoteResetUI < remoteResetUI()

        ### Call the server module of the process/pipeline which name is
        ### the parameter 'id'.
        ### The name of the server function is prefixed by 'mod_' and
        ### suffixed by '_server'. This will give access to its config

        rv$proc.id <- unlist(strsplit(id, "_"))[2]
        rv$proc <- do.call(
          paste0(id, "_server"),
          list(
            id = id,
            dataIn = reactive({
              rv$temp.dataIn
            }),
            steps.enabled = reactive({
              rv$steps.enabled
            }),
            remoteReset = reactive({
              rv$rstBtn() + remoteResetUI()
            }),
            steps.status = reactive({
              rv$steps.status
            }),
            current.pos = reactive({
              rv$current.pos
            }),
            btnEvents = reactive({
              rv$btnEvents
            })
          )
        )

        # Update the reactive value config with the config of the pipeline
        rv$config <- rv$proc$config()
        n <- length(rv$config@steps)
        stepsnames <- names(rv$config@steps)
        rv$steps.status <- setNames(rep(stepStatus$UNDONE, n), nm = stepsnames)

        rv$steps.enabled <- setNames(rep(FALSE, n), nm = stepsnames)
        rv$steps.skipped <- setNames(rep(FALSE, n), nm = stepsnames)
        rv$currentStepName <- reactive({
          stepsnames[rv$current.pos]
        })

        # The process has been reseted or is not concerned
        # Disable all screens of the process
        rv$steps.enabled <- ToggleState_Screens(
          cond = FALSE,
          range = seq_len(length(rv$config@steps)),
          is.enabled = TRUE,
          rv = rv
        )
      },
      priority = 1000
    )
    # nocov end
    output$testTL <- renderUI({
      timeline_process_server(
        id = "process_timeline",
        config = rv$config,
        status = reactive({
          rv$steps.status
        }),
        position = reactive({
          rv$current.pos
        }),
        enabled = reactive({
          rv$steps.enabled
        })
      )

      div(
        class = "testTL", 
        style = paste0(
          "background-color: ", MagellanNTK::default_theme(
            session$userData$usermod
          )$bgcolor_process_timeline, ";",
          "padding-top: ", default_layout$padding_top_process_sidebar, "px;",
          "padding-bottom: ", default_layout$padding_bottom_process_sidebar,
          "px;",
          "padding-left: ", default_layout$padding_left_process_sidebar, "px;",
          "border-bottom: ", default_layout$line_width, "px solid ",
          default_layout$line_color, ";"
        ),
        timeline_process_ui(ns("process_timeline"))
      )
    })


    output$EncapsulateScreens_process_ui <- renderUI({
      len <- length(rv$config@ll.UI)

      tagList(
        lapply(seq_len(len), function(i) {
          if (i == rv$current.pos) {
            div(
              id = ns(GetStepsNames()[i]),
              class = paste0("page_", id),
              rv$config@ll.UI[[i]]
            )
          } else {
            shinyjs::hidden(
              div(
                id = ns(GetStepsNames()[i]),
                class = paste0("page_", id),
                rv$config@ll.UI[[i]]
              )
            )
          }
        })
      )
    })

    # Catch a new value on the parameter 'dataIn()' variable, sent by the
    # caller. This value may be NULL or contain a dataset.
    # nocov start
    observeEvent(dataIn(), ignoreNULL = FALSE, ignoreInit = TRUE, {
      req(rv$config)

      # Get the new dataset in a temporary variable
      rv$temp.dataIn <- dataIn()

      # When executing a single process, the strategy for the dataset
      # is as follows:
      # The results of intermediate processes are not taken into account;
      # only the final result is considered.
      # To do this, all intermediate datasets are deleted, and only
      # the last one is kept
      parts_keepDatasets <- strsplit(session$userData$funcs$keepDatasets, "::",
        fixed = TRUE
      )[[1]]
      rv$temp.dataIn <- do.call(
        getExportedValue(parts_keepDatasets[1], parts_keepDatasets[2]),
        list(
          object = dataIn(),
          range = length(dataIn())
        )
      )

      names(rv$temp.dataIn)[1] <- "Convert"

      parts_SetHistory <- strsplit(session$userData$funcs$SetHistory, "::",
        fixed = TRUE
      )[[1]]
      rv$temp.dataIn[[1]] <- do.call(
        getExportedValue(parts_SetHistory[1], parts_SetHistory[2]),
        list(
          obj = rv$temp.dataIn[[1]],
          history = MagellanNTK::InitializeHistory()
        )
      )

      rv$dataset2EDA <- rv$temp.dataIn

      rv$steps.status <- setNames(
        rep(stepStatus$UNDONE, length(rv$steps.status)),
        nm = names(rv$config@steps)
      )

      # A new dataset has been loaded
      # # Update the different screens in the process
      rv$steps.enabled <- Update_State_Screens(
        is.skipped = is.skipped,
        is.enabled = TRUE,
        rv = rv
      )

      # Enable the first screen
      rv$steps.enabled <- ToggleState_Screens(
        cond = TRUE,
        range = 1,
        is.enabled = TRUE,
        rv = rv
      )
    })

    observeEvent(rv$proc$dataOut()$trigger,
      ignoreNULL = TRUE,
      ignoreInit = TRUE,
      {
        rv$doProceedAction
        # If a value is returned, this is because the
        # # current step has been validated
        rv$steps.status[rv$current.pos] <- stepStatus$VALIDATED

        # Look for new skipped steps
        rv$steps.status <- Discover_Skipped_Steps(rv$steps.status)

        # If it is the first step (description step), then
        # load the dataset in work variable 'dataIn'
        if (rv$current.pos == 1) {
          rv$dataIn <- rv$temp.dataIn

          # Add this for the loading of a dataset in the descciption step
          if (!is.null(rv$proc$dataOut()$value)) {
            rv$dataIn <- rv$proc$dataOut()$value
          }

          if (rv$doProceedAction == "Do_Proceed" &&
            rv$current.pos < length(rv$config@steps)) {
            rv$current.pos <- rv$current.pos + 1
          }
        } # View intermediate datasets
        else if (rv$current.pos > 1 &&
          rv$current.pos < length(rv$config@steps)) {
          rv$dataIn <- rv$proc$dataOut()$value

          if (rv$doProceedAction == "Do_Proceed" &&
            rv$current.pos < length(rv$config@steps)) {
            rv$current.pos <- rv$current.pos + 1
          }
        }
        # Manage the last dataset which is the real one
        # returned by the process
        else if (rv$current.pos == length(rv$config@steps)) {
          # Update the work variable of the nav_process
          # with the dataset returned by the process
          # Thus, the variable rv$temp.dataIn keeps
          # trace of the original dataset sent to
          # this  workflow and will be used in case of
          # reset
          rv$dataIn <- rv$proc$dataOut()$value

          rv$dataset2EDA <- rv$dataIn
          # Update the 'dataOut' reactive value to return
          #  this dataset to the caller. this `nav_process`
          #  is only a bridge between the process and the  caller
          # For a pipeline, the output is updated each
          # time a process has been validated
          dataOut$trigger <- Timestamp()
          dataOut$value <- rv$dataIn
        }
      }
    )

    observeEvent(req(!is.null(rv$position)), ignoreInit = TRUE, {
      pos <- strsplit(rv$position, "_")[[1]][1]

      if (pos == "last") {
        rv$current.pos <- length(rv$config@steps)
      } else if (is.numeric(pos)) {
        rv$current.pos <- rv$position
      }
    })

    observeEvent(input$closeModal, {
      removeModal()
    })

    # Update the current position after a click  on the 'Previous' button
    observeEvent(input$prevBtn, ignoreInit = TRUE, {
      rv$current.pos <- NavPage(
        direction = -1,
        current.pos = rv$current.pos,
        len = length(rv$config@steps)
      )
    })

    # Update the current position after a click on the 'Next' button
    observeEvent(input$nextBtn, ignoreInit = TRUE, {
      rv$current.pos <- NavPage(
        direction = 1,
        current.pos = rv$current.pos,
        len = length(rv$config@steps)
      )
    })

    observeEvent(input$DoProceedBtn, ignoreInit = FALSE, ignoreNULL = TRUE, {
      # Catch the event to send it to the process server
      rv$btnEvents <- paste0(
        names(rv$steps.status)[rv$current.pos],
        "_Do_Proceed_", input$DoProceedBtn
      )
      rv$doProceedAction <- "Do_Proceed"
    })

    observeEvent(input$DoBtn, ignoreInit = FALSE, ignoreNULL = TRUE, {
      # Catch the event to send it to the process server
      rv$btnEvents <- paste0(
        names(rv$steps.status)[rv$current.pos],
        "_Do_", input$DoBtn
      )
      rv$doProceedAction <- "Do"
    })
    # nocov end
    RefineProcessStatus <- function(history, steps.status) {
      req(history)
      req(steps.status)
      steps.status <- setNames(rep(stepStatus$UNDONE, length(steps.status)),
        nm = names(steps.status)
      )

      if (length(steps.status) > 1) {
        steps.status[1] <- stepStatus$VALIDATED
        # It is not Description nor Save processes
        .ind <- which(names(steps.status) %in% history[, "Substep"])
        steps.status[.ind] <- stepStatus$VALIDATED
        steps.status["Save"] <- stepStatus$VALIDATED
      } else if (length(steps.status) == 1 &&
        names(steps.status) == "Description") {
        steps.status[1] <- stepStatus$VALIDATED
      } else if (length(steps.status) == 1 && names(steps.status) == "Save") {
        steps.status[1] <- stepStatus$VALIDATED
      }

      return(steps.status)
    }
    # nocov start
    observeEvent(rv$status, ignoreInit = TRUE, ignoreNULL = TRUE, {
      shinyjs::toggleState("DoProceedBtn",
        condition = unname(rv$status) == stepStatus$UNDONE
      )
      shinyjs::toggleState("DoBtn",
        condition = unname(rv$status) == stepStatus$UNDONE
      )

      if (rv$status == stepStatus$VALIDATED) {
        req(rv$history)
        rv$steps.status <- RefineProcessStatus(rv$history, rv$steps.status)
      } else if (rv$status == stepStatus$UNDONE) {}
    })

    # Catch new status event
    # See https://github.com/daattali/shinyjs/issues/166
    # https://github.com/daattali/shinyjs/issues/25
    observeEvent(rv$steps.status, ignoreInit = TRUE, {
      rv$steps.status <- Discover_Skipped_Steps(rv$steps.status)

      rv$steps.enabled <- Update_State_Screens(
        is.skipped = is.skipped,
        is.enabled = TRUE,
        rv = rv
      )
    })
    # nocov end
    ResetProcess <- function() {
      # The cursor is set to the first step
      rv$current.pos <- 1
      rv$history <- MagellanNTK::InitializeHistory()
      n <- length(rv$config@steps)
      rv$steps.status <- setNames(
        rep(stepStatus$UNDONE, length(rv$steps.status)),
        nm = names(rv$config@steps)
      )
    }
    # nocov start
    observeEvent(rv$rstBtn(), ignoreInit = TRUE, ignoreNULL = TRUE, {
      req(rv$config)
      rv$dataIn <- rv$temp.dataIn <- dataIn()
      ResetProcess()

      req(sendDataIfReset) # Return the NULL value as dataset
      dataOut$trigger <- Timestamp()
      dataOut$value <- stepStatus$RESETED
    })

    observeEvent(remoteResetUI(), ignoreInit = TRUE, ignoreNULL = TRUE, {
      req(rv$config)
      if (rv$prev.remoteResetUI < unname(remoteResetUI())) {
        shiny::withProgress(message = paste0("Reseting UI in process", id), {
          shiny::incProgress(0.5)
          ResetProcess()
          rv$prev.remoteResetUI <- remoteResetUI()
          shiny::incProgress(1)
        })
      }
    })
    # nocov end
    GetStepsNames <- reactive({
      names(rv$config@steps)
    })

    # Define message when the Reset button is clicked
    template_reset_modal_txt <- "This action will reset the current process.
        The input dataset will be the output of the last previous validated
        process and all further datasets will be removed"

    txt <- span(gsub("mode", "mode_Test", template_reset_modal_txt))

    rv$rstBtn <- mod_modalDialog_server(
      id = "rstBtn",
      title = "Reset",
      uiContent = p(txt)
    )
    # nocov start
    observeEvent(rv$current.pos, ignoreInit = FALSE, {
      if (length(rv$config@steps) == 1) {
        shinyjs::toggleState(id = "prevBtn", condition = FALSE)
        shinyjs::toggleState(id = "nextBtn", condition = FALSE)
      } else {
        # If the cursor is not on the first position, show the 'prevBtn'
        shinyjs::toggleState(id = "prevBtn", condition = rv$current.pos != 1)

        # If the cursor is set before the last step, show the 'nextBtn'
        shinyjs::toggleState(
          id = "nextBtn",
          condition = rv$current.pos < length(
            rv$config@steps
          )
        )
      }

      enable.do.Btns <- enable.doProceed.Btns <- FALSE
      len <- length(rv$config@steps)

      enable.do.Btns <- enable.doProceed.Btns <- unname(
        rv$steps.status[rv$current.pos]
      ) != stepStatus$VALIDATED &&
        unname(rv$steps.status[len]) != stepStatus$VALIDATED

      if (len > 1) {
        enable.doProceed.Btns <- enable.doProceed.Btns &&
          rv$current.pos != len
      }

      shinyjs::toggleState("DoProceedBtn", condition = TRUE)
      shinyjs::toggleState("DoBtn", condition = TRUE)

      shinyjs::hide(selector = paste0(".page_", id))
      shinyjs::show(GetStepsNames()[rv$current.pos])
    })
    # nocov end
    # The return value of the nav_process module server
    # The item 'dataOut' has been updated by the module process and it is
    # returned to the function that has called this nav_process module (it
    # can be a module, a Shiny app or another nav_process module for example,
    # nav_process_pipeline)
    list(
      dataOut = reactive({
        dataOut
      }),
      steps.enabled = reactive({
        rv$steps.enabled
      })
    )
  })
}


#' @export
#' @rdname nav_single_process
#' @importFrom shiny fluidPage shinyApp
#'
nav_single_process <- function() {
  server_env <- environment() # will see all dtwclust functions
  server_env$dev_mode <- FALSE

  # Uncomment and Change this for a process workflow
  proc.name <- "PipelineDemo_Preprocessing"
  pipe.name <- "PipelineDemo"
  layout <- c("h")

  path <- system.file(file.path("workflow", pipe.name), package = "MagellanNTK")
  files <- list.files(file.path(path, "R"), full.names = TRUE)
  for (f in files) {
    source(f, local = FALSE, chdir = TRUE)
  }

  app.path <- system.file("www", package = "MagellanNTK")
  source(file.path(app.path, "global.R"), local = FALSE, chdir = TRUE)

  ui <- fluidPage(
    tagList(
      uiOutput("UI")
    )
  )
  # nocov start
  server <- function(input, output, session) {
    session$userData$workflow.path <- path

    rv <- reactiveValues(
      dataIn = NULL,
      dataOut = NULL
    )

    output$UI <- renderUI({
      nav_single_process_ui(proc.name)
    })

    observe({
      rv$dataOut <- nav_single_process_server(
        id = proc.name,
        dataIn = reactive({
          rv$dataIn
        })
      )
    })
  }
  # nocov end
  shiny::shinyApp(ui, server)
}
