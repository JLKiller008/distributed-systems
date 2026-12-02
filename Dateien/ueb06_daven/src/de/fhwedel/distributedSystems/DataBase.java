package de.fhwedel.distributedSystems;

import java.rmi.Remote;
import java.rmi.RemoteException;

/** Remote-Schnittstelle der Datenbank (Aufgabe 6 inkl. Erweiterungen 3a und 3b). */
public interface DataBase extends Remote {
    /** Liefert den Datensatz oder null, wenn es keinen gibt. */
    String getRecord(int index) throws RemoteException;

    void addRecord(int index, String record) throws RemoteException;

    int getSize() throws RemoteException;

    /** 3a: Index zu einem Datensatzwert, -1 wenn der Wert nicht vorkommt. */
    int getIndex(String record) throws RemoteException;

    /** 3b: wie getRecord, aber als serialisierbares Objekt (null, wenn nicht vorhanden). */
    DBResult getRecordObj(int index) throws RemoteException;
}
