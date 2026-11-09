class_name ExternalLinks
extends RefCounted
## The only place the app hands a web address to the system browser.
## Rules: https only, and only addresses that are registered sources.
## Callers must put this behind the grown-ups gate (InfoButton); children
## never reach it directly. The app itself makes no network connections.


static func is_allowed(url: String, sources: Array) -> bool:
	if not url.begins_with("https://"):
		return false
	for source in sources:
		if typeof(source) == TYPE_DICTIONARY and str(source.get("url", "")) == url:
			return true
	return false


## Returns true if the browser was asked to open the page.
static func open(url: String, sources: Array) -> bool:
	if not is_allowed(url, sources):
		push_warning("ExternalLinks: refused to open '%s' (not a registered https source)" % url)
		return false
	return OS.shell_open(url) == OK
