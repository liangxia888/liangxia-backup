// 提取论坛所有链接
var links = Array.from(document.querySelectorAll('a')).map(function(a) { return a.href; });
var unique = Array.from(new Set(links));
JSON.stringify(unique.slice(0, 100), null, 2);
