import Foundation

struct Patterns {
    let detailsOpen = /<details[^>\n]*>?/.ignoresCase()
    let detailsClose = /<\/details>/.ignoresCase()
    let footnoteDefinition = /\[\^([^\]\s]+)\]:[ ]?(.*)/
    let linkDefinition =
        /\[([^\]^][^\]]*)\]:[ ]*(<[^>]*>|\S+)(?:[ ]+(?:"([^"]*)"|'([^']*)'|\(([^)]*)\)))?[ ]*/
    let task = /\[([ xX])\](?:[ ]|$)/
    let decimalEntity = /&#([0-9]{1,7});/
    let hexEntity = /&#[xX]([0-9a-fA-F]{1,6});/
    let namedEntity = /&([A-Za-z][A-Za-z0-9]{1,31});/
    let htmlTag = /<(\/?)([A-Za-z][A-Za-z0-9-]*)((?:\s+[^<>]*?)?)\s*\/?>/
    let htmlAttribute = /([A-Za-z_:][A-Za-z0-9_.:-]*)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+))/
    let uriAutolink = /<([A-Za-z][A-Za-z0-9+.\-]{1,31}:[^\s<>]*)>/
    let emailAutolink =
        /<([A-Za-z0-9.!#$%&'*+\/=?^_`{|}~\-]+@[A-Za-z0-9](?:[A-Za-z0-9\-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9\-]{0,61}[A-Za-z0-9])?)*)>/
    let htmlComment = /<!--[\s\S]*?-->/
    let inlineTag =
        /<\/?[A-Za-z][A-Za-z0-9\-]*(?:\s+[A-Za-z_:][A-Za-z0-9_.:\-]*(?:\s*=\s*(?:[^\s"'=<>`]+|'[^']*'|"[^"]*"))?)*\s*\/?>/
    let addresses = /(?:https?:\/\/|www\.)[^\s<]+/
    let addressesAndEmails =
        /(?:https?:\/\/|www\.)[^\s<]+|[A-Za-z0-9._+\-]{1,64}@[A-Za-z0-9\-]{1,63}(?:\.[A-Za-z0-9\-]{1,63}){1,8}/
    let shortcode = /:([a-z0-9_+\-]+):/
    let detailsTag = /<details(?=[\s>]|$)/.ignoresCase()
    let codeSpan = /`[^`]*`/
    let delimiterCell = /:?-+:?/
}
