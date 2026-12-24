import { db } from "./index";
import { categories } from "./schema";

const CATEGORY_IDS = {
    LAPTOPOVI: "00000000-0000-0000-0000-000000000e01",
    TELEFONI: "00000000-0000-0000-0000-000000000e02",
    OPREMA: "00000000-0000-0000-0000-000000000e03",
} as const;

await db.insert(categories).values([
    { id: CATEGORY_IDS.LAPTOPOVI, name: "Laptopovi" },
    { id: CATEGORY_IDS.TELEFONI, name: "Telefoni" },
    { id: CATEGORY_IDS.OPREMA, name: "Oprema" },
]).onConflictDoNothing();

process.exit(0);
