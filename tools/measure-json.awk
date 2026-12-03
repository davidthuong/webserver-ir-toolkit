# Runtime helper for measure-corpus.sh: strict bounded JSONL, no eval/interpreter.
# GNU awk on RHEL 7 is sufficient. Inputs: batch sha256 list, then scanner JSONL.
# Scanner strings use literal UTF-8 plus ASCII \u00XX escapes; reject other escaped
# codepoints rather than guess. Every relevant count is checked before emitting.
function fail(why) {
  print "invalid/incomplete batch JSON: " why > "/dev/stderr"
  failed=1; exit 2
}
function ws() { while (substr(s,pos,1) ~ /^[ \t\r\n]$/) pos++ }
function string(    out,c,e,h,n,i) {
  if (substr(s,pos++,1) != "\"") fail("expected string")
  out=""
  while (pos <= length(s)) {
    c=substr(s,pos++,1)
    if (c == "\"") return out
    if (c ~ /[[:cntrl:]]/) fail("unescaped control")
    if (c != "\\") { out=out c; continue }
    e=substr(s,pos++,1)
    if (e == "\"" || e == "\\" || e == "/") out=out e
    else if (e == "n") out=out "\n"
    else if (e == "r") out=out "\r"
    else if (e == "t") out=out "\t"
    else if (e == "b") out=out sprintf("%c",8)
    else if (e == "f") out=out sprintf("%c",12)
    else if (e == "u") {
      h=substr(s,pos,4)
      if (length(h) != 4 || h ~ /[^0-9A-Fa-f]/) fail("invalid unicode escape")
      n=0
      for (i=1;i<=4;i++) n=n*16+index("0123456789abcdef",tolower(substr(h,i,1)))-1
      if (n == 0 || n > 127) fail("unsupported escaped codepoint")
      out=out sprintf("%c",n); pos+=4
    } else fail("invalid string escape")
  }
  fail("unterminated string")
}
function value(path,depth,    c,key,child,idx,token) {
  if (depth > 20) fail("nesting limit")
  ws(); c=substr(s,pos,1)
  if (c == "{") {
    T[path]="object"; pos++; ws()
    if (substr(s,pos,1) == "}") { pos++; return }
    while (1) {
      ws(); key=string()
      if (key == "" || key ~ /[\/[:cntrl:]]/) fail("unsupported object key")
      child=path "/" key
      if (child in T) fail("duplicate key")
      ws(); if (substr(s,pos++,1) != ":") fail("expected colon")
      value(child,depth+1); ws(); c=substr(s,pos++,1)
      if (c == "}") return
      if (c != ",") fail("expected object separator")
    }
  }
  if (c == "[") {
    T[path]="array"; A[path]=0; pos++; ws()
    if (substr(s,pos,1) == "]") { pos++; return }
    while (1) {
      idx=A[path]++; value(path "/" idx,depth+1); ws(); c=substr(s,pos++,1)
      if (c == "]") return
      if (c != ",") fail("expected array separator")
    }
  }
  if (c == "\"") { T[path]="string"; V[path]=string(); return }
  token=substr(s,pos)
  if (match(token,/^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?/)) {
    T[path]="number"; V[path]=substr(token,1,RLENGTH); pos+=RLENGTH; return
  }
  if (substr(token,1,4) == "true" || substr(token,1,4) == "null") {
    T[path]=substr(token,1,4); V[path]=T[path]; pos+=4; return
  }
  if (substr(token,1,5) == "false") { T[path]="false"; V[path]="false"; pos+=5; return }
  fail("invalid value")
}
function isstr(path,want) { return T[path] == "string" && V[path] == want }
function integer(path) { return T[path] == "number" && V[path] ~ /^(0|[1-9][0-9]*)$/ }
BEGIN {
  total=0
  prefix=ENVIRON["IR_MEASURE_BATCH_DIR"] "/"
  version=ENVIRON["IR_MEASURE_EXPECTED_VERSION"]
  required[6]=1; required[7]=1; required[16]=1; required[17]=1
}
FILENAME == ARGV[1] {
  if (length($0) != 64 || $0 ~ /[^0-9a-f]/ || $0 in expected) fail("invalid batch manifest")
  expected[$0]=1; denominator++; next
}
{
  if (summary) fail("record after summary")
  if (length($0) > 1048576) fail("record size limit")
  delete V; delete T; delete A
  s=$0; pos=1; value("",0); ws()
  if (pos <= length(s) || T[""] != "object" || T["/type"] != "string") fail("malformed record")
  records++; type=V["/type"]
  if (records == 1) {
    if (type != "run" || !isstr("/tool","webshell-triage.sh") ||
        !isstr("/version",version) || T["/schema"] != "number" || V["/schema"] != 1 || T["/root"] != "true" ||
        T["/roots"] != "array" || A["/roots"] != 1 || !isstr("/roots/0",substr(prefix,1,length(prefix)-1))) fail("first run metadata")
    next
  }
  if (type == "run") fail("duplicate run")
  if (type == "finding") {
    total++
    if (T["/section"] != "string") fail("finding section type")
    section=V["/section"]; n[section]++
    if (section in required && T["/path"] == "string" && index(V["/path"],prefix) == 1) {
      base=substr(V["/path"],length(prefix)+1)
      if (length(base) != 68 || substr(base,65) != ".php" || !(substr(base,1,64) in expected)) fail("unexpected batch finding path")
      hits[substr(base,1,64) ":" section]=1
    }
    next
  }
  if (type == "section") {
    section=V["/id"]
    if (section in required) {
      if (T["/id"] != "string" || sections[section]++ || !isstr("/status","ran") ||
          T["/truncated"] != "false" || !integer("/findings")) fail("section " section " unavailable/truncated/duplicate")
      declared[section]=V["/findings"]
    }
    next
  }
  if (type == "summary") {
    summary=1
    if (!integer("/findings_total") || V["/findings_total"] != total) fail("summary finding count")
    for (section in required) {
      path="/sections/" section
      if (sections[section] != 1 || !isstr(path "/status","ran") ||
          !integer(path "/findings") || V[path "/findings"] != n[section]+0 ||
          declared[section] != n[section]+0) fail("missing/inconsistent section " section)
    }
    next
  }
  if (type != "inventory" && type != "check") fail("unknown record type")
}
END {
  if (failed) exit 2
  if (!denominator || !summary || records < 6) fail("missing run/sections/final summary")
  for (sha in expected) {
    any=0
    for (section in required) if ((sha ":" section) in hits) any=1
    printf "%s\t%d\t%d\t%d\t%d\t%d\n",sha,any,((sha ":6") in hits),((sha ":7") in hits),((sha ":16") in hits),((sha ":17") in hits)
  }
}
