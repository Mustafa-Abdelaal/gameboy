class_name ShopItem
extends RefCounted
## One thing for sale in a shop.

enum Kind { CHARACTER, HEAL }

var kind: Kind
## CHARACTER items only.
var character: CharacterData
var price: int
var sold := false
