package de.fhwedel.distributedSystems;

import java.rmi.RemoteException;
import java.util.HashMap;
import java.util.Map;

/**
 * Das eigentliche Server-Objekt (Aufgabe 1a). Die Logik entspricht der Datenbank aus ueb03/ueb05.
 * RMI ruft die Methoden aus mehreren Threads auf, daher synchronized.
 */
public class DataBaseImpl implements DataBase {
    private final Map<Integer, String> records = new HashMap<>();

    @Override
    public synchronized String getRecord(int index) throws RemoteException {
        String record = records.get(index);
        System.out.println("getRecord(" + index + ") -> " + record);
        return record;
    }

    @Override
    public synchronized void addRecord(int index, String record) throws RemoteException {
        if (record == null) { // null waere von "nicht vorhanden" nicht unterscheidbar und wuerde getIndex zum Absturz bringen
            throw new IllegalArgumentException("record must not be null");
        }
        records.put(index, record);
        System.out.println("addRecord(" + index + ", " + record + ") -> size " + records.size());
    }

    @Override
    public synchronized int getSize() throws RemoteException {
        System.out.println("getSize() -> " + records.size());
        return records.size();
    }

    @Override
    public synchronized int getIndex(String record) throws RemoteException {
        int found = -1;
        for (Map.Entry<Integer, String> e : records.entrySet()) {
            if (e.getValue().equals(record) && (found == -1 || e.getKey() < found)) {
                found = e.getKey(); // bei mehrfachen Treffern der kleinste Index (deterministisch)
            }
        }
        System.out.println("getIndex(" + record + ") -> " + found);
        return found;
    }

    @Override
    public synchronized DBResult getRecordObj(int index) throws RemoteException {
        String record = records.get(index);
        System.out.println("getRecordObj(" + index + ") -> " + record);
        if (record == null) return null;
        DBResult result = new DBResult();
        result.setKey(index);
        result.setValue(record);
        return result;
    }
}
