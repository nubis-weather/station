// Copyright 2026 Stefan Prodan.
// SPDX-License-Identifier: Apache-2.0

package main

import (
	"os"

	"github.com/stefanprodan/podinfo/v7/pkg/app"
)

// uiMessage is shown by the web UI and returned by the API; set it to the
// repository description.
const uiMessage = "Nubis station service: ground station observations"

func main() {
	os.Exit(app.Run(os.Args[1:],
		app.WithDefault("ui-message", uiMessage),
	))
}
