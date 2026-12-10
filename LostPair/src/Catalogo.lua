local C = {}
-- Título, rareza, importe ofrecido, tasación, autenticidad, tono, pista, cliente.
C.pairs = {
 {"Eclipse 01","Legendary",1450,2700,true,"38455C","A star under the insole. Five stitches along the seam.","Uma"},
 {"Eclipse 01","Legendary",1900,260,false,"38455C","The insole has a diamond. The label says first edition.","Teo"},
 {"Half Moon · left","Rare",580,960,true,"598981","Three copper stitches. The right shoe is missing.","Nilo"},
 {"Solar Ribbon","Common",420,790,true,"D38449","The amber sole and stripes match the archive.","Ada"},
 {"Half Moon · right","Rare",480,900,true,"598981","Three copper stitches. This is the right shoe.","Inés"},
 {"Velvet Haze","Epic",970,1820,true,"926591","Violet mesh with double cream piping.","Vera"},
 {"Jade Dragon","Mythic",2200,4100,true,"397560","Three jade panels and a gold tongue.","Sol"}
}
C.news = {
 "CONFIRMED  /  Nébula launches Eclipse 01. Look for a star under the first edition’s insole.",
 "ARCHIVE  /  Marea made each Half Moon separately. Look for three copper stitches on each shoe.",
 "CULTURE  /  Dancer Ada is bringing back Solar Ribbon for her next show.",
 "RUMOR  /  A green Senda box was spotted at the night market. Its contents are still a mystery."
}
C.brands = {"Nébula","Marea","Senda"}
C.stores = {"Garage","Boutique","Gallery"}
return C
