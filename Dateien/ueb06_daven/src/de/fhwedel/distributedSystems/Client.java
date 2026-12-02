package de.fhwedel.distributedSystems;

import java.io.FileInputStream;
import java.io.FileNotFoundException;
import java.io.IOException;
import java.io.ObjectInputStream;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * RMI-Client (Aufgaben 2 und 3): liest den Stub aus der Datei, schreibt die Testdaten,
 * liest 4103 und 4107, prueft getSize sowie getIndex und getRecordObj.
 * Aufruf: java de.fhwedel.distributedSystems.Client [stubdatei]
 */
public class Client {
    public static void main(String[] args) throws Exception {
        DataBase db = readStubFromFile(args.length > 0 ? args[0] : "database.stub");

        System.out.println("getSize() vorher: " + db.getSize());

        Map<Integer, String> data = new LinkedHashMap<>();
        data.put(4101, "Appen");
        data.put(4102, "Ahrensburg");
        data.put(4103, "Wedel");
        data.put(4104, "Aumühle");
        data.put(4105, "Seevetal");
        data.put(4106, "Quickborn");
        for (Map.Entry<Integer, String> e : data.entrySet()) {
            db.addRecord(e.getKey(), e.getValue());
        }

        for (int index : new int[]{4103, 4107}) {
            System.out.println("getRecord(" + index + "): " + db.getRecord(index)); // null, wenn nicht vorhanden
        }
        System.out.println("getSize(): " + db.getSize() + " (erwartet: " + data.size() + ")");

        // 3a
        System.out.println("getIndex(Wedel): " + db.getIndex("Wedel"));
        System.out.println("getIndex(Hamburg): " + db.getIndex("Hamburg"));

        // 3b
        for (int index : new int[]{4103, 4107}) {
            DBResult r = db.getRecordObj(index);
            System.out.println("getRecordObj(" + index + "): "
                    + (r == null ? "null" : "key=" + r.getKey() + ", value=" + r.getValue()));
        }
    }

    private static DataBase readStubFromFile(String fileName)
            throws FileNotFoundException, IOException, ClassNotFoundException {
        /* Deserialize stub using Java Serialization */
        FileInputStream fis = new FileInputStream(fileName);
        ObjectInputStream in = new ObjectInputStream(fis);
        DataBase remoteObj = (DataBase) in.readObject();
        in.close();
        return remoteObj;
    }
}
