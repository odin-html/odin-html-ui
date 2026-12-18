/* Tests for document, in the package as every component's are, and through the
public API only: what is worth stating is the shell a page is written inside and
where its closing tags land, which the caller's braces decide.

The expected markup is restated rather than built from the constants in
document.odin -- the htmx URL and its integrity hash above all. The duplication
is the point: moving htmx to another release has to change both, and a hash that
moved on one side alone would otherwise pass here and be refused by the browser.

`make test` builds without -debug, so VITE_DEV is false and the release links are
the ones asserted. The development shell is stated too, behind `when`, and is
what a run with -define:VITE_DEV=true checks. */
package layout

import "core:testing"

import "html:html/h"

@(private = "file")
rendered :: proc(t: ^testing.T, body: proc()) -> string {
	out, err := h.render_to_string(body, context.temp_allocator)
	testing.expect_value(t, err, nil)
	return out
}

@(private = "file")
HEAD_OPEN ::
	`<!DOCTYPE html><html lang="en"><head>` +
	`<meta charset="utf-8">` +
	`<meta name="viewport" content="width=device-width, initial-scale=1">`

@(private = "file")
HTMX_TAGS ::
	`<meta name="htmx-config" content="transitions:true">` +
	`<script src="https://cdn.jsdelivr.net/npm/htmx.org@4.0.0-beta6" ` +
	`integrity="sha384-6lyVbhrs13b9z7mLOpt/N6R76rtkEBWgCjAXRs/DSWyi2AMnQSs10ijWk+PI8n7W" ` +
	`crossorigin="anonymous"></script>`

when VITE_DEV {
	@(private = "file")
	ASSETS_HEAD ::
		`<link rel="stylesheet" href="http://localhost:5173/index.css">` +
		`<script type="module" src="http://localhost:5173/@vite/client"></script>` +
		HTMX_TAGS +
		`<script type="module" src="http://localhost:5173/index.ts"></script>`
} else {
	@(private = "file")
	ASSETS_HEAD ::
		`<link rel="stylesheet" href="/assets/index.css">` +
		HTMX_TAGS +
		`<script type="module" src="/assets/index.js"></script>`
}

@(private = "file")
BODY_OPEN :: `<body class="min-h-screen bg-background text-foreground">`

/* The whole shell, byte for byte: the head in its order (htmx's config meta
before htmx, htmx before the deferred bundle), and the caller's children inside
<body>, whose closing tag and the html's land at the end of the caller's block. */
@(test)
test_document_shell :: proc(t: ^testing.T) {
	out := rendered(t, proc() {
		{document("Items")
			{h.h1(); h.text("Items")}
		}
	})
	testing.expect_value(
		t,
		out,
		HEAD_OPEN + `<title>Items</title>` + ASSETS_HEAD + `</head>` +
		BODY_OPEN + `<h1>Items</h1></body></html>`,
	)
}

/* A page with nothing in it is still a complete document: the render reports
no error, and body and html are closed. */
@(test)
test_document_empty_body :: proc(t: ^testing.T) {
	out := rendered(t, proc() {
		{document("Empty")}
	})
	testing.expect_value(
		t,
		out,
		HEAD_OPEN + `<title>Empty</title>` + ASSETS_HEAD + `</head>` + BODY_OPEN + `</body></html>`,
	)
}

/* The title is text, escaped like any other: a page titled from data cannot
write markup into <head>. A quote is left as it is, as in any text content --
only an attribute value needs it escaped. */
@(test)
test_document_title_is_escaped :: proc(t: ^testing.T) {
	out := rendered(t, proc() {
		{document(`<b>Tom & "Jerry"</b>`)}
	})
	testing.expect_value(
		t,
		out,
		HEAD_OPEN + `<title>&lt;b&gt;Tom &amp; "Jerry"&lt;/b&gt;</title>` + ASSETS_HEAD +
		`</head>` + BODY_OPEN + `</body></html>`,
	)
}

/* What follows the document's block is outside it: the deferred close runs at
the end of the caller's block, not at the end of the render. */
@(test)
test_document_closes_at_callers_block :: proc(t: ^testing.T) {
	out := rendered(t, proc() {
		{document("x")}
		h.comment("after")
	})
	testing.expect_value(
		t,
		out,
		HEAD_OPEN + `<title>x</title>` + ASSETS_HEAD + `</head>` + BODY_OPEN + `</body></html><!--after-->`,
	)
}
