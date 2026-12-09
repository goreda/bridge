# Writes probe files probes/NN.vtt and probes/index.tsv (id, class, text). Fixtures are INVENTED.
import os
H = "WEBVTT\n\n"
C = "00:00.000 --> 00:01.000\nhello\n"
R = lambda body: H + "REGION\n" + body + "\n\n" + C
rows = [
 # id, class (V = valid per syntax, I = invalid per syntax but tolerated by the parsing algorithm, P = parser policy limit), description, text
 ("G01","V","region with all six settings", R("id:r1 width:40% lines:3 regionanchor:0%,100% viewportanchor:10%,90% scroll:up")),
 ("G02","V","lines:0 (one or more ASCII digits, syntax-valid)", R("id:r1 lines:0")),
 ("G03","V","lines:00003 leading zeros", R("id:r1 lines:00003")),
 ("G04","V","lines with 20 digits (fits no Int)", R("id:r1 lines:99999999999999999999")),
 ("G05","V","settings on separate lines of one block", R("id:r1\nwidth:40%\nlines:3")),
 ("G06","V","settings separated by tabs", R("id:r1\twidth:40%\tlines:3")),
 ("G07","V","REGION header followed by spaces and a tab", H + "REGION \t \nid:r1\n\n" + C),
 ("G08","V","region block with CRLF line ends", (H + "REGION\nid:r1 width:40%\n\n" + C).replace("\n","\r\n")),
 ("G09","V","percentages 0%, 100%, 0.5%, 100.0%, 00040%", R("id:r1 width:100.0% regionanchor:0%,0.5% viewportanchor:100%,00040%")),
 ("G10","V","id only", R("id:r1")),
 ("G11","V","id containing a colon, non-ASCII", R("id:r\u00e9:2")),
 ("G12","V","cue uses the region by id", H + "REGION\nid:r1 width:40%\n\n00:00.000 --> 00:01.000 region:r1\nhello\n"),
 ("G14","I","width:100.5% (out of range, algorithm ignores)", R("id:r1 width:100.5%")),
 ("G15","I","unknown region setting name (algorithm ignores)", R("id:r1 colour:red")),
 ("G16","I","duplicate region setting, last wins in the algorithm", R("id:r1 width:40% width:50%")),
 ("G17","I","region setting without a colon (algorithm skips)", R("id:r1 junk")),
 ("G18","I","empty value width: (colon last, algorithm skips)", R("id:r1 width:")),
 ("G19","I","scroll:down (algorithm ignores)", R("id:r1 scroll:down")),
 ("G20","I","regionanchor with one percentage (algorithm ignores)", R("id:r1 regionanchor:50%")),
 ("G21","I","duplicate region id (later definition replaces in the algorithm)", H + "REGION\nid:a width:10%\n\nREGION\nid:a width:20%\n\n" + C),
 ("G22","I","region block without an id setting (empty identifier in the algorithm)", R("width:40%")),
 ("G23","I","REGION header alone, no settings line", H + "REGION\n\n" + C),
 ("G24","I","upper-case setting name ID:r1 (case-sensitive, unknown)", R("ID:r1")),
 ("G25","I","lines:+3 and lines:3.5 (not ASCII digits only, algorithm skips)", R("id:r1 lines:+3 lines:3.5")),
 ("G26","I","percentage .5% and 5.% (not WebVTT percentages)", R("id:r1 width:.5%")),
 ("G27","I","id containing -->", R("id:a-->b")),
 ("G28","I","cue refers to an undefined region id (6.3 tolerates)", H + "00:00.000 --> 00:01.000 region:nope\nhello\n"),
 ("G29","I","REGION block after the first cue (not a region in the algorithm)", H + C + "\nREGION\nid:r1\n\n00:02.000 --> 00:03.000\nbye\n"),
 ("T01","V","cue text with c, i, b, u, v, lang, ruby, rt tags", H + "00:00.000 --> 00:01.000\n<c.red.big>a</c> <i>b</i> <b>c</b> <u>d</u> <v Bob>e</v> <lang en>f</lang> <ruby>g<rt>h</rt></ruby>\n"),
 ("T02","V","unknown tag, unclosed tags, stray end tags", H + "00:00.000 --> 00:01.000\n<foo>x</foo> <b>unclosed </i> </c> <>\n"),
 ("T03","V","timestamp tags, one valid, one invalid", H + "00:00.000 --> 00:02.000\na <00:00.500> b <00:99.000> c\n"),
 ("T04","V","character references and a lone ampersand and less-than", H + "00:00.000 --> 00:01.000\n&amp; &lt; &bogus; & a < b\n"),
 ("T05","V","payload that is only tags", H + "00:00.000 --> 00:01.000\n<b></b>\n"),
 ("T06","V","voice tag without annotation, class with empty names", H + "00:00.000 --> 00:01.000\n<v>x</v> <c..>y</c>\n"),
 ("T07","V","payload line that starts with NOTE, STYLE, REGION, WEBVTT", H + "00:00.000 --> 00:01.000\nNOTE x\nSTYLE\nREGION\nWEBVTT\n"),
 ("T08","V","whitespace-only payload line (not a blank line)", H + "00:00.000 --> 00:01.000\nfirst\n   \nthird\n"),
 ("T09","V","payload with U+0000, U+2028, U+00A0", H + "00:00.000 --> 00:01.000\na\u0000b\u2028c\u00a0d\n"),
 ("T10","I","payload line containing --> (algorithm: ends the cue)", H + "00:00.000 --> 00:01.000\nbefore\nmid --> mid\nafter\n"),
 ("T11","P","payload line of 65537 scalars (parser limit maxLineScalars 65536)", H + "00:00.000 --> 00:01.000\n" + "a"*65537 + "\n"),
 ("T12","V","payload line of exactly 65536 scalars", H + "00:00.000 --> 00:01.000\n" + "a"*65536 + "\n"),
]
os.makedirs("probes", exist_ok=True)
with open("probes/index.tsv","w") as ix:
    for i,c,d,t in rows:
        open(f"probes/{i}.vtt","w",newline="").write(t)
        ix.write(f"{i}\t{c}\t{d}\n")
print(len(rows),"files")
